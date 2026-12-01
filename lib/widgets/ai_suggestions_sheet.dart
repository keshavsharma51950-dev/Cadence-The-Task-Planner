import 'package:flutter/material.dart';

import '../models/task.dart';
import '../state/planner_controller.dart';

class AISuggestionsPanel extends StatefulWidget {
  const AISuggestionsPanel({
    super.key,
    required this.controller,
  });

  final PlannerController controller;

  @override
  State<AISuggestionsPanel> createState() => _AISuggestionsPanelState();
}

class _AISuggestionsPanelState extends State<AISuggestionsPanel> {
  final _focusController = TextEditingController();
  bool _scheduleApplied = false;

  @override
  void dispose() {
    _focusController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ctrl = widget.controller;
    final taskNamesById = {for (final t in ctrl.allTasks) t.id: t.title};

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'AI Planner',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(
                  ctrl.selectedDateIso,
                  style: TextStyle(
                    fontSize: 12,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _focusController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Focus goal (optional)',
                    hintText: 'e.g., Ship mobile navigation polish by 3pm',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<EnergyCadence>(
                  segments: EnergyCadence.values
                      .map(
                        (e) => ButtonSegment(
                          value: e,
                          label: Text(e.label, style: const TextStyle(fontSize: 12)),
                        ),
                      )
                      .toList(),
                  selected: {ctrl.energyCadence},
                  onSelectionChanged: (set) =>
                      ctrl.setEnergyCadence(set.first),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: ctrl.isSuggesting
                            ? null
                            : () => ctrl.generateSuggestions(
                                  focusGoal: _focusController.text,
                                ),
                        icon: ctrl.isSuggesting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.auto_awesome, size: 18),
                        label: Text(
                            ctrl.isSuggesting ? 'Thinking...' : 'Suggest tasks'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: ctrl.isScheduling
                            ? null
                            : () {
                                setState(() => _scheduleApplied = false);
                                ctrl.buildDaySchedule();
                              },
                        icon: ctrl.isScheduling
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.schedule, size: 18),
                        label: Text(
                            ctrl.isScheduling ? 'Planning...' : 'Schedule day'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (ctrl.aiError != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      ctrl.aiError!,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onErrorContainer,
                      ),
                    ),
                  ),
                if (ctrl.schedulePlan != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Proposed time blocks',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            FilledButton.tonal(
                              onPressed: _scheduleApplied
                                  ? null
                                  : () {
                                      ctrl.applySchedulePlan();
                                      setState(() => _scheduleApplied = true);
                                    },
                              child: Text(_scheduleApplied
                                  ? 'Times applied'
                                  : 'Apply times'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          ctrl.schedulePlan!.planNote,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...ctrl.schedulePlan!.blocks.map(
                          (b) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    taskNamesById[b.taskId] ?? 'Task',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  b.suggestedTime,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.primary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (ctrl.aiSummary != null && ctrl.aiSummary!.isNotEmpty) ...[
                  Text(
                    ctrl.aiSummary!,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (ctrl.suggestions.isEmpty && ctrl.schedulePlan == null)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Text(
                      'Tap Suggest tasks for context-aware Gemini additions via google_generative_ai, or Schedule day to organize open work.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ...ctrl.suggestions.map(
                  (item) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                item.title,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.tonal(
                              onPressed: item.added
                                  ? null
                                  : () => ctrl.acceptSuggestion(item),
                              child: Text(item.added ? 'Added' : 'Add'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.rationale,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${item.project.label} · ${item.durationMinutes}m · ${item.suggestedTime} · ${item.priority.label}',
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
