import 'package:flutter/material.dart';

import '../models/task.dart';

class TaskTile extends StatefulWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.isBreakingDown,
    required this.onToggleComplete,
    required this.onToggleSubtask,
    required this.onBreakDown,
    required this.onEdit,
    required this.onDelete,
    this.scheduleReason,
  });

  final PlannerTask task;
  final bool isBreakingDown;
  final VoidCallback onToggleComplete;
  final ValueChanged<String> onToggleSubtask;
  final VoidCallback onBreakDown;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final String? scheduleReason;

  @override
  State<TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends State<TaskTile> {
  bool _expanded = true;

  Color _priorityColor(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return switch (widget.task.priority) {
      TaskPriority.high => scheme.error,
      TaskPriority.medium => const Color(0xFFD97706),
      TaskPriority.low => scheme.onSurfaceVariant,
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final task = widget.task;
    final completedSubtasks = task.subtasks.where((s) => s.completed).length;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      color: scheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: Checkbox(
                    value: task.completed,
                    onChanged: (_) => widget.onToggleComplete(),
                    shape: const CircleBorder(),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: InkWell(
                    onTap: widget.onEdit,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              decoration: task.completed
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: task.completed
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface,
                            ),
                          ),
                          if (task.notes != null && task.notes!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              task.notes!,
                              style: TextStyle(
                                fontSize: 13,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                task.project.label,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: scheme.onSurface,
                                ),
                              ),
                              Text(
                                '·',
                                style: TextStyle(color: scheme.onSurfaceVariant),
                              ),
                              Text(
                                '${task.durationMinutes}m',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              if (task.scheduledTime != null) ...[
                                Text(
                                  '·',
                                  style: TextStyle(
                                      color: scheme.onSurfaceVariant),
                                ),
                                Text(
                                  task.scheduledTime!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ],
                              Text(
                                '·',
                                style: TextStyle(color: scheme.onSurfaceVariant),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.flag_outlined,
                                    size: 13,
                                    color: _priorityColor(context),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    task.priority.label,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: _priorityColor(context),
                                    ),
                                  ),
                                ],
                              ),
                              if (widget.scheduleReason != null) ...[
                                Text(
                                  '·',
                                  style: TextStyle(
                                      color: scheme.onSurfaceVariant),
                                ),
                                Text(
                                  widget.scheduleReason!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: scheme.primary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!task.completed)
                  IconButton(
                    tooltip: 'Break down with Gemini',
                    onPressed: widget.isBreakingDown ? null : widget.onBreakDown,
                    icon: widget.isBreakingDown
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(Icons.auto_awesome, color: scheme.primary),
                  ),
                IconButton(
                  tooltip: 'Delete task',
                  onPressed: widget.onDelete,
                  icon: Icon(Icons.delete_outline,
                      color: scheme.onSurfaceVariant),
                ),
              ],
            ),
            if (task.subtasks.isNotEmpty) ...[
              const Divider(height: 12),
              InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  child: Row(
                    children: [
                      Icon(
                        _expanded
                            ? Icons.keyboard_arrow_down
                            : Icons.keyboard_arrow_right,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$completedSubtasks of ${task.subtasks.length} steps',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (_expanded)
                ...task.subtasks.map(
                  (sub) => CheckboxListTile(
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: sub.completed,
                    onChanged: (_) => widget.onToggleSubtask(sub.id),
                    title: Text(
                      sub.title,
                      style: TextStyle(
                        fontSize: 13,
                        decoration:
                            sub.completed ? TextDecoration.lineThrough : null,
                        color: sub.completed
                            ? scheme.onSurfaceVariant
                            : scheme.onSurface,
                      ),
                    ),
                    secondary: sub.durationMinutes != null
                        ? Text(
                            '${sub.durationMinutes}m',
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          )
                        : null,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
