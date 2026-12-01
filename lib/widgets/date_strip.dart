import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../state/planner_controller.dart';

class DateStrip extends StatelessWidget {
  const DateStrip({
    super.key,
    required this.selectedDateIso,
    required this.tasks,
    required this.onSelectDate,
  });

  final String selectedDateIso;
  final List<PlannerTask> tasks;
  final ValueChanged<String> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = DateTime.now();

    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 7,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final day = today.add(Duration(days: index));
          final iso = PlannerController.formatIsoDate(day);
          final isSelected = iso == selectedDateIso;
          final openCount =
              tasks.where((t) => t.dateIso == iso && !t.completed).length;

          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onSelectDate(iso),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 68,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              decoration: BoxDecoration(
                color: isSelected ? scheme.primary : scheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected ? scheme.primary : scheme.outlineVariant,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    index == 0 ? 'Today' : DateFormat('E').format(day),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: isSelected
                          ? scheme.onPrimary.withValues(alpha: 0.85)
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${day.day}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color:
                          isSelected ? scheme.onPrimary : scheme.onSurface,
                    ),
                  ),
                  Text(
                    openCount > 0 ? '$openCount due' : 'clear',
                    style: TextStyle(
                      fontSize: 10,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: isSelected
                          ? scheme.onPrimary.withValues(alpha: 0.85)
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
