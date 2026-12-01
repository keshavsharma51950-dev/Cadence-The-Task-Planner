import 'dart:convert';

import 'package:google_generative_ai/google_generative_ai.dart';

import '../models/task.dart';

class GeminiPlannerException implements Exception {
  const GeminiPlannerException(this.message);
  final String message;

  @override
  String toString() => message;
}

class GeminiPlannerService {
  GeminiPlannerService({String? apiKey})
      : _apiKey =
            apiKey ?? const String.fromEnvironment('GEMINI_API_KEY');

  static const String _modelName = 'gemini-4-hydrogen';
  final String _apiKey;

  void _ensureApiKey() {
    if (_apiKey.trim().isEmpty) {
      throw const GeminiPlannerException(
        'Missing GEMINI_API_KEY. Run Flutter with --dart-define=GEMINI_API_KEY=your_key.',
      );
    }
  }

  GenerativeModel _createModel({
    required String systemInstruction,
    required Schema responseSchema,
  }) {
    _ensureApiKey();
    return GenerativeModel(
      model: _modelName,
      apiKey: _apiKey,
      systemInstruction: Content.system(systemInstruction),
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: responseSchema,
      ),
    );
  }

  Future<AISuggestionBundle> suggestTasks({
    required List<PlannerTask> currentTasks,
    required String targetDateIso,
    TaskProject? projectFilter,
    required EnergyCadence energyCadence,
    String focusGoal = '',
  }) async {
    final schema = Schema.object(
      properties: {
        'summary': Schema.string(
          description:
              'One concise sentence summarizing today workload balance.',
        ),
        'suggestions': Schema.array(
          items: Schema.object(
            properties: {
              'title': Schema.string(
                description: 'Actionable task title (4-9 words).',
              ),
              'rationale': Schema.string(
                description: 'One-sentence reason why this fits today.',
              ),
              'project': Schema.string(
                description: 'One of: Product, Engineering, Design, Personal.',
              ),
              'priority': Schema.string(
                description: 'One of: high, medium, low.',
              ),
              'durationMinutes': Schema.integer(
                description: 'Estimated minutes between 10 and 90.',
              ),
              'suggestedTime': Schema.string(
                description: '24-hour HH:mm start slot.',
              ),
              'subtasks': Schema.array(
                items: Schema.string(),
                description: '2 to 3 short concrete checklist steps.',
              ),
            },
            requiredProperties: [
              'title',
              'rationale',
              'project',
              'priority',
              'durationMinutes',
              'suggestedTime',
              'subtasks',
            ],
          ),
        ),
      },
      requiredProperties: ['summary', 'suggestions'],
    );

    final model = _createModel(
      systemInstruction:
          'You are a pragmatic productivity planner inside a Material 3 Flutter task app. '
          'Suggest realistic, non-duplicate tasks tailored to the user task list, energy cadence, and goal.',
      responseSchema: schema,
    );

    final digest = currentTasks
        .take(25)
        .map(
          (t) =>
              '- [${t.completed ? "done" : "open"}] "${t.title}" (${t.project.label}, ${t.priority.label}, ${t.durationMinutes}m, date: ${t.dateIso})',
        )
        .join('\n');

    final prompt = '''
Target planning date: $targetDateIso
Project filter: ${projectFilter?.label ?? 'All'}
Energy cadence: ${energyCadence.label}
${focusGoal.trim().isNotEmpty ? 'Focus goal: "${focusGoal.trim()}"' : 'No custom goal entered; infer complementary high-leverage actions.'}

Current tasks:
${digest.isEmpty ? '(No tasks logged yet)' : digest}

Return 3 to 4 crisp, actionable task suggestions with realistic durations and 2-3 checklist steps each.
''';

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      final raw = response.text;
      if (raw == null || raw.trim().isEmpty) {
        throw const GeminiPlannerException(
          'Gemini returned an empty response. Please try again.',
        );
      }

      final map = jsonDecode(raw) as Map<String, dynamic>;
      final rawList = (map['suggestions'] as List<dynamic>? ?? []);
      final now = DateTime.now().millisecondsSinceEpoch;

      final items = rawList.asMap().entries.map((entry) {
        final item = entry.value as Map<String, dynamic>;
        return AISuggestionItem(
          id: 'ai-$now-${entry.key}',
          title: item['title'] as String? ?? 'Untitled task',
          rationale: item['rationale'] as String? ?? '',
          project: TaskProjectX.fromString(item['project'] as String? ?? ''),
          priority: TaskPriorityX.fromString(item['priority'] as String? ?? ''),
          durationMinutes: (item['durationMinutes'] as num?)?.toInt() ?? 30,
          suggestedTime: item['suggestedTime'] as String? ?? '10:00',
          subtasks: (item['subtasks'] as List<dynamic>? ?? [])
              .map((s) => s.toString())
              .toList(),
        );
      }).toList();

      return AISuggestionBundle(
        summary: map['summary'] as String? ?? '',
        suggestions: items,
      );
    } on GenerativeAIException catch (e) {
      throw GeminiPlannerException('Gemini error: ${e.message}');
    }
  }

  Future<({String tip, List<SubTask> subtasks})> breakDownTask({
    required PlannerTask task,
  }) async {
    final schema = Schema.object(
      properties: {
        'tip': Schema.string(
          description: 'One short execution tip to start smoothly.',
        ),
        'subtasks': Schema.array(
          items: Schema.object(
            properties: {
              'title': Schema.string(
                description: 'Action step starting with a verb.',
              ),
              'durationMinutes': Schema.integer(
                description: 'Estimated minutes for this step.',
              ),
            },
            requiredProperties: ['title', 'durationMinutes'],
          ),
        ),
      },
      requiredProperties: ['tip', 'subtasks'],
    );

    final model = _createModel(
      systemInstruction:
          'Decompose complex tasks into 3 to 5 sequential, bite-sized steps starting with an action verb.',
      responseSchema: schema,
    );

    final prompt = '''
Task: "${task.title}"
Project: ${task.project.label}
Estimated total duration: ${task.durationMinutes} minutes
${task.notes?.isNotEmpty == true ? 'Notes: ${task.notes}' : ''}
''';

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      final raw = response.text;
      if (raw == null || raw.trim().isEmpty) {
        throw const GeminiPlannerException(
          'Gemini returned an empty task breakdown.',
        );
      }

      final map = jsonDecode(raw) as Map<String, dynamic>;
      final rawSteps = (map['subtasks'] as List<dynamic>? ?? []);
      final now = DateTime.now().millisecondsSinceEpoch;

      final subtasks = rawSteps.asMap().entries.map((entry) {
        final step = entry.value as Map<String, dynamic>;
        return SubTask(
          id: 'st-$now-${entry.key}',
          title: step['title'] as String? ?? 'Next step',
          durationMinutes: (step['durationMinutes'] as num?)?.toInt() ?? 10,
        );
      }).toList();

      return (
        tip: map['tip'] as String? ?? '',
        subtasks: subtasks,
      );
    } on GenerativeAIException catch (e) {
      throw GeminiPlannerException('Gemini error: ${e.message}');
    }
  }

  Future<DailySchedulePlan> scheduleDay({
    required List<PlannerTask> openTasks,
    required String targetDateIso,
    required String dayStartTime,
    required EnergyCadence energyCadence,
  }) async {
    if (openTasks.isEmpty) {
      throw const GeminiPlannerException(
        'Add at least one open task to build a schedule.',
      );
    }

    final schema = Schema.object(
      properties: {
        'planNote': Schema.string(
          description: 'One concise sentence explaining the rhythm of this day.',
        ),
        'blocks': Schema.array(
          items: Schema.object(
            properties: {
              'taskId': Schema.string(
                description: 'Exact id from the input task list.',
              ),
              'suggestedTime': Schema.string(
                description: 'Non-overlapping 24h HH:mm start time.',
              ),
              'reason': Schema.string(
                description: 'Brief 4-10 word rationale for this slot.',
              ),
            },
            requiredProperties: ['taskId', 'suggestedTime', 'reason'],
          ),
        ),
      },
      requiredProperties: ['planNote', 'blocks'],
    );

    final model = _createModel(
      systemInstruction:
          'You are a daily time-blocking assistant. Assign realistic non-overlapping 24h HH:mm start times to the exact taskIds provided.',
      responseSchema: schema,
    );

    final lines = openTasks
        .map(
          (t) =>
              '- id="${t.id}" | title="${t.title}" | priority=${t.priority.name} | duration=${t.durationMinutes}m | current=${t.scheduledTime ?? "unscheduled"}',
        )
        .join('\n');

    final prompt = '''
Target date: $targetDateIso
Start time: $dayStartTime
Energy cadence: ${energyCadence.label}

Open tasks:
$lines
''';

    try {
      final response = await model.generateContent([Content.text(prompt)]);
      final raw = response.text;
      if (raw == null || raw.trim().isEmpty) {
        throw const GeminiPlannerException(
          'Gemini returned an empty schedule plan.',
        );
      }

      final map = jsonDecode(raw) as Map<String, dynamic>;
      final rawBlocks = (map['blocks'] as List<dynamic>? ?? []);
      final blocks = rawBlocks.map((entry) {
        final b = entry as Map<String, dynamic>;
        return ScheduleBlockItem(
          taskId: b['taskId'] as String? ?? '',
          suggestedTime: b['suggestedTime'] as String? ?? dayStartTime,
          reason: b['reason'] as String? ?? '',
        );
      }).toList();

      return DailySchedulePlan(
        planNote: map['planNote'] as String? ?? '',
        blocks: blocks,
      );
    } on GenerativeAIException catch (e) {
      throw GeminiPlannerException('Gemini error: ${e.message}');
    }
  }
}
