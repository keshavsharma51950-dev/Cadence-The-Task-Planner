import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cadence_task_planner/models/task.dart';
import 'package:cadence_task_planner/state/planner_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('PlannerTask round-trip JSON serialization preserves subtasks', () {
    const original = PlannerTask(
      id: 't-42',
      title: 'Verify Material 3 task sheet',
      notes: 'Check bottom inset padding',
      project: TaskProject.engineering,
      priority: TaskPriority.high,
      dateIso: '2026-11-30',
      scheduledTime: '09:30',
      durationMinutes: 45,
      completed: false,
      subtasks: [
        SubTask(id: 's-1', title: 'Test keyboard inset', durationMinutes: 15),
      ],
      aiOrigin: true,
    );

    final encoded = PlannerTask.encodeList([original]);
    final decoded = PlannerTask.decodeList(encoded);

    expect(decoded.length, 1);
    expect(decoded.first.id, original.id);
    expect(decoded.first.project, TaskProject.engineering);
    expect(decoded.first.priority, TaskPriority.high);
    expect(decoded.first.subtasks.length, 1);
    expect(decoded.first.subtasks.first.title, 'Test keyboard inset');
    expect(decoded.first.aiOrigin, isTrue);
  });

  test('PlannerController adds, toggles, and filters tasks', () async {
    final controller = PlannerController();
    final initialCount = controller.allTasks.length;

    controller.addTask(
      PlannerTask(
        id: 't-new',
        title: 'Write pub.dev Gemini integration',
        project: TaskProject.product,
        priority: TaskPriority.high,
        dateIso: controller.todayIso,
        durationMinutes: 30,
      ),
    );

    expect(controller.allTasks.length, initialCount + 1);

    controller.setSearchQuery('pub.dev');
    expect(controller.filteredTasks.length, 1);
    expect(controller.filteredTasks.first.id, 't-new');

    controller.toggleComplete('t-new');
    expect(controller.filteredTasks.first.completed, isTrue);

    controller.clearCompleted();
    expect(controller.allTasks.any((t) => t.id == 't-new'), isFalse);
  });
}
