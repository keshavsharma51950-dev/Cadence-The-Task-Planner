import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/task.dart';
import '../services/gemini_planner_service.dart';

enum PlannerView { today, upcoming, all, completed }

class PlannerController extends ChangeNotifier {
  PlannerController({GeminiPlannerService? geminiService})
      : _gemini = geminiService ?? GeminiPlannerService() {
    _selectedDateIso = formatIsoDate(DateTime.now());
    _tasks = _seedTasks();
    _loadPersisted();
  }

  static const _tasksStorageKey = 'cadence_flutter_tasks_v1';
  static const _themeStorageKey = 'cadence_flutter_dark_v1';

  final GeminiPlannerService _gemini;

  List<PlannerTask> _tasks = [];
  PlannerView _activeView = PlannerView.today;
  TaskProject? _projectFilter;
  TaskPriority? _priorityFilter;
  late String _selectedDateIso;
  String _searchQuery = '';
  bool _isDark = false;

  // AI Studio state
  EnergyCadence _energyCadence = EnergyCadence.steady;
  bool _isSuggesting = false;
  bool _isScheduling = false;
  String? _breakingDownTaskId;
  String? _aiError;
  String? _aiSummary;
  List<AISuggestionItem> _suggestions = [];
  DailySchedulePlan? _schedulePlan;
  final Map<String, String> _scheduleReasons = {};

  List<PlannerTask> get allTasks => List.unmodifiable(_tasks);
  PlannerView get activeView => _activeView;
  TaskProject? get projectFilter => _projectFilter;
  TaskPriority? get priorityFilter => _priorityFilter;
  String get selectedDateIso => _selectedDateIso;
  String get searchQuery => _searchQuery;
  bool get isDark => _isDark;
  EnergyCadence get energyCadence => _energyCadence;
  bool get isSuggesting => _isSuggesting;
  bool get isScheduling => _isScheduling;
  String? get breakingDownTaskId => _breakingDownTaskId;
  String? get aiError => _aiError;
  String? get aiSummary => _aiSummary;
  List<AISuggestionItem> get suggestions => List.unmodifiable(_suggestions);
  DailySchedulePlan? get schedulePlan => _schedulePlan;
  Map<String, String> get scheduleReasons => Map.unmodifiable(_scheduleReasons);

  String get todayIso => formatIsoDate(DateTime.now());

  static String formatIsoDate(DateTime date) =>
      DateFormat('yyyy-MM-dd').format(date);

  List<PlannerTask> get filteredTasks {
    final query = _searchQuery.trim().toLowerCase();
    final today = todayIso;

    final list = _tasks.where((t) {
      if (_projectFilter != null && t.project != _projectFilter) {
        return false;
      }
      if (_priorityFilter != null && t.priority != _priorityFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchTitle = t.title.toLowerCase().contains(query);
        final matchNotes = (t.notes ?? '').toLowerCase().contains(query);
        if (!matchTitle && !matchNotes) return false;
      }
      return switch (_activeView) {
        PlannerView.today => t.dateIso == _selectedDateIso,
        PlannerView.upcoming => t.dateIso.compareTo(today) > 0 && !t.completed,
        PlannerView.completed => t.completed,
        PlannerView.all => true,
      };
    }).toList();

    list.sort((a, b) {
      if (a.completed != b.completed) return a.completed ? 1 : -1;
      final dateCmp = a.dateIso.compareTo(b.dateIso);
      if (dateCmp != 0) return dateCmp;
      final timeCmp =
          (a.scheduledTime ?? '99:99').compareTo(b.scheduledTime ?? '99:99');
      if (timeCmp != 0) return timeCmp;
      return a.priority.index.compareTo(b.priority.index);
    });
    return list;
  }

  Future<void> _loadPersisted() async {
    final prefs = await SharedPreferences.getInstance();
    _isDark = prefs.getBool(_themeStorageKey) ?? false;
    final encoded = prefs.getString(_tasksStorageKey);
    if (encoded != null && encoded.isNotEmpty) {
      try {
        final decoded = PlannerTask.decodeList(encoded);
        if (decoded.isNotEmpty) {
          _tasks = decoded;
        }
      } catch (_) {
        // Keep seeded defaults if stored JSON is malformed
      }
    }
    notifyListeners();
  }

  Future<void> _persistTasks() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tasksStorageKey, PlannerTask.encodeList(_tasks));
  }

  Future<void> toggleTheme() async {
    _isDark = !_isDark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeStorageKey, _isDark);
  }

  void setView(PlannerView view) {
    _activeView = view;
    if (view == PlannerView.today) {
      _selectedDateIso = todayIso;
    }
    notifyListeners();
  }

  void setProjectFilter(TaskProject? project) {
    _projectFilter = project;
    notifyListeners();
  }

  void setPriorityFilter(TaskPriority? priority) {
    _priorityFilter = priority;
    notifyListeners();
  }

  void setSelectedDate(String dateIso) {
    _selectedDateIso = dateIso;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setEnergyCadence(EnergyCadence cadence) {
    _energyCadence = cadence;
    notifyListeners();
  }

  void addTask(PlannerTask task) {
    _tasks = [task, ..._tasks];
    notifyListeners();
    _persistTasks();
  }

  void updateTask(PlannerTask updated) {
    _tasks = _tasks.map((t) => t.id == updated.id ? updated : t).toList();
    notifyListeners();
    _persistTasks();
  }

  void toggleComplete(String taskId) {
    _tasks = _tasks
        .map((t) => t.id == taskId ? t.copyWith(completed: !t.completed) : t)
        .toList();
    notifyListeners();
    _persistTasks();
  }

  void toggleSubtask(String taskId, String subtaskId) {
    _tasks = _tasks.map((t) {
      if (t.id != taskId) return t;
      final nextSubs = t.subtasks
          .map((s) => s.id == subtaskId ? s.copyWith(completed: !s.completed) : s)
          .toList();
      return t.copyWith(subtasks: nextSubs);
    }).toList();
    notifyListeners();
    _persistTasks();
  }

  void deleteTask(String taskId) {
    _tasks = _tasks.where((t) => t.id != taskId).toList();
    notifyListeners();
    _persistTasks();
  }

  void clearCompleted() {
    _tasks = _tasks.where((t) => !t.completed).toList();
    notifyListeners();
    _persistTasks();
  }

  void acceptSuggestion(AISuggestionItem suggestion) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final task = PlannerTask(
      id: 'task-$now',
      title: suggestion.title,
      notes: suggestion.rationale,
      project: suggestion.project,
      priority: suggestion.priority,
      dateIso: _selectedDateIso,
      scheduledTime: suggestion.suggestedTime,
      durationMinutes: suggestion.durationMinutes,
      subtasks: suggestion.subtasks
          .asMap()
          .entries
          .map((e) => SubTask(id: 'st-$now-${e.key}', title: e.value))
          .toList(),
      aiOrigin: true,
    );
    addTask(task);
    _suggestions = _suggestions
        .map((s) => s.id == suggestion.id ? s.copyWith(added: true) : s)
        .toList();
    notifyListeners();
  }

  Future<void> generateSuggestions({String focusGoal = ''}) async {
    _aiError = null;
    _isSuggesting = true;
    notifyListeners();
    try {
      final result = await _gemini.suggestTasks(
        currentTasks: _tasks,
        targetDateIso: _selectedDateIso,
        projectFilter: _projectFilter,
        energyCadence: _energyCadence,
        focusGoal: focusGoal,
      );
      _aiSummary = result.summary;
      _suggestions = result.suggestions;
    } catch (e) {
      _aiError = e.toString();
    } finally {
      _isSuggesting = false;
      notifyListeners();
    }
  }

  Future<String?> breakDownTask(PlannerTask task) async {
    _aiError = null;
    _breakingDownTaskId = task.id;
    notifyListeners();
    try {
      final result = await _gemini.breakDownTask(task: task);
      final updated = task.copyWith(
        subtasks: [...task.subtasks, ...result.subtasks],
      );
      updateTask(updated);
      return result.tip;
    } catch (e) {
      _aiError = e.toString();
      return null;
    } finally {
      _breakingDownTaskId = null;
      notifyListeners();
    }
  }

  Future<void> buildDaySchedule({String dayStartTime = '09:00'}) async {
    _aiError = null;
    _isScheduling = true;
    notifyListeners();
    try {
      final openForDay = _tasks
          .where((t) => t.dateIso == _selectedDateIso && !t.completed)
          .toList();
      final target = openForDay.isNotEmpty
          ? openForDay
          : _tasks.where((t) => !t.completed).take(8).toList();

      _schedulePlan = await _gemini.scheduleDay(
        openTasks: target,
        targetDateIso: _selectedDateIso,
        dayStartTime: dayStartTime,
        energyCadence: _energyCadence,
      );
    } catch (e) {
      _aiError = e.toString();
    } finally {
      _isScheduling = false;
      notifyListeners();
    }
  }

  void applySchedulePlan() {
    final plan = _schedulePlan;
    if (plan == null) return;

    final timeById = {for (final b in plan.blocks) b.taskId: b.suggestedTime};
    _scheduleReasons
      ..clear()
      ..addEntries(plan.blocks.map((b) => MapEntry(b.taskId, b.reason)));

    _tasks = _tasks.map((t) {
      final nextTime = timeById[t.id];
      return nextTime != null
          ? t.copyWith(scheduledTime: nextTime, dateIso: _selectedDateIso)
          : t;
    }).toList();
    notifyListeners();
    _persistTasks();
  }

  List<PlannerTask> _seedTasks() {
    final now = DateTime.now();
    final today = formatIsoDate(now);
    final tomorrow = formatIsoDate(now.add(const Duration(days: 1)));

    return [
      PlannerTask(
        id: 'task-1',
        title: 'Refine Material 3 bottom sheet spring physics',
        notes: 'Verify 44px minimum touch targets across task actions.',
        project: TaskProject.engineering,
        priority: TaskPriority.high,
        dateIso: today,
        scheduledTime: '09:30',
        durationMinutes: 45,
        subtasks: const [
          SubTask(
            id: 'st-1a',
            title: 'Benchmark drag velocity on 120Hz display',
            completed: true,
            durationMinutes: 15,
          ),
          SubTask(
            id: 'st-1b',
            title: 'Adjust snap threshold to 35% viewport height',
            durationMinutes: 15,
          ),
        ],
      ),
      PlannerTask(
        id: 'task-2',
        title: 'Finalize Q4 roadmap priorities with design leads',
        project: TaskProject.product,
        priority: TaskPriority.high,
        dateIso: today,
        scheduledTime: '11:00',
        durationMinutes: 60,
      ),
      PlannerTask(
        id: 'task-3',
        title: 'Audit dark mode surface contrast across cards',
        project: TaskProject.design,
        priority: TaskPriority.medium,
        dateIso: today,
        scheduledTime: '14:00',
        durationMinutes: 30,
      ),
      PlannerTask(
        id: 'task-4',
        title: 'Write integration tests for offline task persistence',
        project: TaskProject.engineering,
        priority: TaskPriority.high,
        dateIso: tomorrow,
        scheduledTime: '10:00',
        durationMinutes: 50,
      ),
    ];
  }
}
