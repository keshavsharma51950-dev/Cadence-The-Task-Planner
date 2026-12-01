import 'dart:convert';

enum TaskPriority { high, medium, low }

enum TaskProject { product, engineering, design, personal }

enum EnergyCadence { deepFocus, steady, light }

extension TaskPriorityX on TaskPriority {
  String get label => switch (this) {
        TaskPriority.high => 'High priority',
        TaskPriority.medium => 'Medium priority',
        TaskPriority.low => 'Low priority',
      };

  static TaskPriority fromString(String value) {
    return switch (value.toLowerCase()) {
      'high' => TaskPriority.high,
      'low' => TaskPriority.low,
      _ => TaskPriority.medium,
    };
  }
}

extension TaskProjectX on TaskProject {
  String get label => switch (this) {
        TaskProject.product => 'Product',
        TaskProject.engineering => 'Engineering',
        TaskProject.design => 'Design',
        TaskProject.personal => 'Personal',
      };

  static TaskProject fromString(String value) {
    return switch (value.toLowerCase()) {
      'engineering' => TaskProject.engineering,
      'design' => TaskProject.design,
      'personal' => TaskProject.personal,
      _ => TaskProject.product,
    };
  }
}

extension EnergyCadenceX on EnergyCadence {
  String get label => switch (this) {
        EnergyCadence.deepFocus => 'Deep focus',
        EnergyCadence.steady => 'Steady',
        EnergyCadence.light => 'Light',
      };
}

class SubTask {
  const SubTask({
    required this.id,
    required this.title,
    this.completed = false,
    this.durationMinutes,
  });

  final String id;
  final String title;
  final bool completed;
  final int? durationMinutes;

  SubTask copyWith({
    String? id,
    String? title,
    bool? completed,
    int? durationMinutes,
  }) {
    return SubTask(
      id: id ?? this.id,
      title: title ?? this.title,
      completed: completed ?? this.completed,
      durationMinutes: durationMinutes ?? this.durationMinutes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'completed': completed,
        'durationMinutes': durationMinutes,
      };

  factory SubTask.fromJson(Map<String, dynamic> json) => SubTask(
        id: json['id'] as String,
        title: json['title'] as String,
        completed: json['completed'] as bool? ?? false,
        durationMinutes: json['durationMinutes'] as int?,
      );
}

class PlannerTask {
  const PlannerTask({
    required this.id,
    required this.title,
    this.notes,
    required this.project,
    required this.priority,
    required this.dateIso,
    this.scheduledTime,
    required this.durationMinutes,
    this.completed = false,
    this.subtasks = const [],
    this.aiOrigin = false,
  });

  final String id;
  final String title;
  final String? notes;
  final TaskProject project;
  final TaskPriority priority;
  final String dateIso; // yyyy-MM-dd
  final String? scheduledTime; // HH:mm
  final int durationMinutes;
  final bool completed;
  final List<SubTask> subtasks;
  final bool aiOrigin;

  PlannerTask copyWith({
    String? id,
    String? title,
    String? notes,
    TaskProject? project,
    TaskPriority? priority,
    String? dateIso,
    String? scheduledTime,
    int? durationMinutes,
    bool? completed,
    List<SubTask>? subtasks,
    bool? aiOrigin,
  }) {
    return PlannerTask(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      project: project ?? this.project,
      priority: priority ?? this.priority,
      dateIso: dateIso ?? this.dateIso,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      completed: completed ?? this.completed,
      subtasks: subtasks ?? this.subtasks,
      aiOrigin: aiOrigin ?? this.aiOrigin,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'notes': notes,
        'project': project.name,
        'priority': priority.name,
        'dateIso': dateIso,
        'scheduledTime': scheduledTime,
        'durationMinutes': durationMinutes,
        'completed': completed,
        'subtasks': subtasks.map((s) => s.toJson()).toList(),
        'aiOrigin': aiOrigin,
      };

  factory PlannerTask.fromJson(Map<String, dynamic> json) => PlannerTask(
        id: json['id'] as String,
        title: json['title'] as String,
        notes: json['notes'] as String?,
        project: TaskProjectX.fromString(json['project'] as String? ?? ''),
        priority: TaskPriorityX.fromString(json['priority'] as String? ?? ''),
        dateIso: json['dateIso'] as String,
        scheduledTime: json['scheduledTime'] as String?,
        durationMinutes: json['durationMinutes'] as int? ?? 30,
        completed: json['completed'] as bool? ?? false,
        subtasks: (json['subtasks'] as List<dynamic>? ?? [])
            .map((e) => SubTask.fromJson(e as Map<String, dynamic>))
            .toList(),
        aiOrigin: json['aiOrigin'] as bool? ?? false,
      );

  static String encodeList(List<PlannerTask> tasks) =>
      jsonEncode(tasks.map((t) => t.toJson()).toList());

  static List<PlannerTask> decodeList(String source) {
    final raw = jsonDecode(source) as List<dynamic>;
    return raw
        .map((e) => PlannerTask.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

class AISuggestionItem {
  const AISuggestionItem({
    required this.id,
    required this.title,
    required this.rationale,
    required this.project,
    required this.priority,
    required this.durationMinutes,
    required this.suggestedTime,
    required this.subtasks,
    this.added = false,
  });

  final String id;
  final String title;
  final String rationale;
  final TaskProject project;
  final TaskPriority priority;
  final int durationMinutes;
  final String suggestedTime;
  final List<String> subtasks;
  final bool added;

  AISuggestionItem copyWith({bool? added}) => AISuggestionItem(
        id: id,
        title: title,
        rationale: rationale,
        project: project,
        priority: priority,
        durationMinutes: durationMinutes,
        suggestedTime: suggestedTime,
        subtasks: subtasks,
        added: added ?? this.added,
      );
}

class AISuggestionBundle {
  const AISuggestionBundle({
    required this.summary,
    required this.suggestions,
  });

  final String summary;
  final List<AISuggestionItem> suggestions;
}

class ScheduleBlockItem {
  const ScheduleBlockItem({
    required this.taskId,
    required this.suggestedTime,
    required this.reason,
  });

  final String taskId;
  final String suggestedTime;
  final String reason;
}

class DailySchedulePlan {
  const DailySchedulePlan({
    required this.planNote,
    required this.blocks,
  });

  final String planNote;
  final List<ScheduleBlockItem> blocks;
}
