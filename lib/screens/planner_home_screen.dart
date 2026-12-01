import 'package:flutter/material.dart';

import '../models/task.dart';
import '../state/planner_controller.dart';
import '../widgets/ai_suggestions_sheet.dart';
import '../widgets/date_strip.dart';
import '../widgets/task_editor_sheet.dart';
import '../widgets/task_tile.dart';

class PlannerHomeScreen extends StatefulWidget {
  const PlannerHomeScreen({
    super.key,
    required this.controller,
  });

  final PlannerController controller;

  @override
  State<PlannerHomeScreen> createState() => _PlannerHomeScreenState();
}

class _PlannerHomeScreenState extends State<PlannerHomeScreen> {
  final _quickController = TextEditingController();
  final _searchController = TextEditingController();
  int _mobileIndex = 0;

  @override
  void dispose() {
    _quickController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openEditor({PlannerTask? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => TaskEditorSheet(
        existingTask: existing,
        defaultDateIso: widget.controller.selectedDateIso,
        defaultProject: widget.controller.projectFilter,
        onSave: (task) {
          if (existing == null) {
            widget.controller.addTask(task);
          } else {
            widget.controller.updateTask(task);
          }
        },
      ),
    );
  }

  void _quickAdd() {
    final title = _quickController.text.trim();
    if (title.isEmpty) return;
    final ctrl = widget.controller;
    ctrl.addTask(
      PlannerTask(
        id: 'task-${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        project: ctrl.projectFilter ?? TaskProject.product,
        priority: ctrl.priorityFilter ?? TaskPriority.medium,
        dateIso: ctrl.selectedDateIso,
        durationMinutes: 30,
      ),
    );
    _quickController.clear();
  }

  Future<void> _handleBreakDown(PlannerTask task) async {
    final tip = await widget.controller.breakDownTask(task);
    if (!mounted || tip == null || tip.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${task.title}: $tip')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final width = MediaQuery.sizeOf(context).width;
        final isWide = width >= 960;
        final isDesktop = width >= 1200;
        final tasks = ctrl.filteredTasks;
        final hasCompleted = ctrl.allTasks.any((t) => t.completed);

        final plannerBody = Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchController,
                onChanged: ctrl.setSearchQuery,
                decoration: InputDecoration(
                  hintText: 'Search tasks...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: ctrl.searchQuery.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchController.clear();
                            ctrl.setSearchQuery('');
                          },
                          icon: const Icon(Icons.close, size: 18),
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              if (ctrl.activeView == PlannerView.today) ...[
                DateStrip(
                  selectedDateIso: ctrl.selectedDateIso,
                  tasks: ctrl.allTasks,
                  onSelectDate: ctrl.setSelectedDate,
                ),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _quickController,
                      onSubmitted: (_) => _quickAdd(),
                      decoration: InputDecoration(
                        hintText:
                            'Quick add to ${(ctrl.projectFilter ?? TaskProject.product).label}...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _quickAdd,
                    child: const Text('Quick add'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('All projects'),
                      selected: ctrl.projectFilter == null,
                      onSelected: (_) => ctrl.setProjectFilter(null),
                    ),
                    const SizedBox(width: 6),
                    ...TaskProject.values.map(
                      (proj) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(proj.label),
                          selected: ctrl.projectFilter == proj,
                          onSelected: (_) => ctrl.setProjectFilter(
                            ctrl.projectFilter == proj ? null : proj,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: const Text('All priorities'),
                            selected: ctrl.priorityFilter == null,
                            onSelected: (_) => ctrl.setPriorityFilter(null),
                          ),
                          const SizedBox(width: 6),
                          ...TaskPriority.values.map(
                            (p) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(
                                  p.name[0].toUpperCase() + p.name.substring(1),
                                ),
                                selected: ctrl.priorityFilter == p,
                                onSelected: (_) => ctrl.setPriorityFilter(
                                  ctrl.priorityFilter == p ? null : p,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (hasCompleted)
                    TextButton(
                      onPressed: ctrl.clearCompleted,
                      child: const Text('Clear done'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: tasks.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Nothing scheduled here yet',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            FilledButton.icon(
                              onPressed: () => _openEditor(),
                              icon: const Icon(Icons.add),
                              label: const Text('Add first task'),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        itemCount: tasks.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final task = tasks[index];
                          return TaskTile(
                            task: task,
                            isBreakingDown: ctrl.breakingDownTaskId == task.id,
                            onToggleComplete: () =>
                                ctrl.toggleComplete(task.id),
                            onToggleSubtask: (subId) =>
                                ctrl.toggleSubtask(task.id, subId),
                            onBreakDown: () => _handleBreakDown(task),
                            onEdit: () => _openEditor(existing: task),
                            onDelete: () => ctrl.deleteTask(task.id),
                            scheduleReason: ctrl.scheduleReasons[task.id],
                          );
                        },
                      ),
              ),
            ],
          ),
        );

        return Scaffold(
          appBar: AppBar(
            title: const Text('Cadence'),
            actions: [
              IconButton(
                tooltip: ctrl.isDark ? 'Light mode' : 'Dark mode',
                onPressed: ctrl.toggleTheme,
                icon: Icon(
                  ctrl.isDark ? Icons.light_mode : Icons.dark_mode_outlined,
                ),
              ),
              if (isWide)
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: FilledButton.icon(
                    onPressed: () => _openEditor(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add task'),
                  ),
                ),
            ],
          ),
          body: Row(
            children: [
              if (isWide)
                NavigationRail(
                  selectedIndex: ctrl.activeView.index,
                  onDestinationSelected: (i) =>
                      ctrl.setView(PlannerView.values[i]),
                  labelType: NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.today_outlined),
                      selectedIcon: Icon(Icons.today),
                      label: Text('Today'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.calendar_month_outlined),
                      selectedIcon: Icon(Icons.calendar_month),
                      label: Text('Upcoming'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.inbox_outlined),
                      selectedIcon: Icon(Icons.inbox),
                      label: Text('All'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.check_circle_outline),
                      selectedIcon: Icon(Icons.check_circle),
                      label: Text('Done'),
                    ),
                  ],
                ),
              Expanded(
                child: isWide || _mobileIndex != 2
                    ? plannerBody
                    : Padding(
                        padding: const EdgeInsets.all(16),
                        child: AISuggestionsPanel(controller: ctrl),
                      ),
              ),
              if (isDesktop)
                SizedBox(
                  width: 390,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 16, 20, 16),
                    child: AISuggestionsPanel(controller: ctrl),
                  ),
                ),
            ],
          ),
          floatingActionButton: isWide || _mobileIndex == 2
              ? null
              : FloatingActionButton(
                  onPressed: () => _openEditor(),
                  child: const Icon(Icons.add),
                ),
          bottomNavigationBar: isWide
              ? null
              : NavigationBar(
                  selectedIndex: _mobileIndex,
                  onDestinationSelected: (idx) {
                    setState(() => _mobileIndex = idx);
                    if (idx == 0) ctrl.setView(PlannerView.today);
                    if (idx == 1) ctrl.setView(PlannerView.upcoming);
                    if (idx == 3) ctrl.setView(PlannerView.all);
                  },
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.today_outlined),
                      label: 'Today',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.calendar_month_outlined),
                      label: 'Upcoming',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.auto_awesome_outlined),
                      label: 'AI Studio',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.inbox_outlined),
                      label: 'All',
                    ),
                  ],
                ),
        );
      },
    );
  }
}
