import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_failure.dart';
import '../../../../shared/widgets/app_error_view.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/skeleton_loader.dart';
import '../../domain/entities/task.dart';
import '../providers/tasks_providers.dart';
import '../widgets/task_card.dart';
import 'task_editor_screen.dart';

class TasksScreen extends ConsumerWidget {
  const TasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tasksControllerProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasks'),
        actions: [
          IconButton(
            tooltip: 'Refresh tasks',
            onPressed: () => ref.read(tasksControllerProvider.notifier).load(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add_task_rounded),
        label: const Text('New Task'),
      ),
      body: state.when(
        loading: () => const SkeletonLoader(),
        error: (_, __) => AppErrorView(
          message: AppFailure.load.message,
          onRetry: () => ref.read(tasksControllerProvider.notifier).load(),
        ),
        data: (tasksState) => _TaskListContent(state: tasksState),
      ),
    );
  }

  static Future<void> _openEditor(
    BuildContext context, {
    Task? task,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TaskEditorScreen(task: task),
      ),
    );
  }
}

class _TaskListContent extends ConsumerWidget {
  const _TaskListContent({required this.state});

  final TasksState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(tasksControllerProvider.notifier);
    final visibleTasks = state.visibleTasks;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: controller.load,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              sliver: SliverToBoxAdapter(
                child: _SearchAndFilters(state: state),
              ),
            ),
            if (visibleTasks.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.checklist_rounded,
                  title: 'No tasks found',
                  message: 'Create a new task to get started.',
                  action: FilledButton.icon(
                    onPressed: () => TasksScreen._openEditor(context),
                    icon: const Icon(Icons.add_task_rounded),
                    label: const Text('Create Task'),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index.isOdd) return const SizedBox(height: 12);
                      final task = visibleTasks[index ~/ 2];
                      return TaskCard(
                        key: ValueKey(task.id),
                        task: task,
                        onTap: () => TasksScreen._openEditor(
                          context,
                          task: task,
                        ),
                        onToggleCompletion: () => controller.toggleCompletion(task),
                        onDelete: () => _confirmDelete(context, ref, task),
                      );
                    },
                    childCount: visibleTasks.length * 2 - 1,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Task task,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('This will permanently delete "${task.title}".'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonalIcon(
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(tasksControllerProvider.notifier).delete(task.id);
    final asyncState = ref.read(tasksControllerProvider);
    if (asyncState.hasError && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppFailure.delete.message)),
      );
    }
  }
}

class _SearchAndFilters extends ConsumerWidget {
  const _SearchAndFilters({required this.state});

  final TasksState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(tasksControllerProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          onChanged: controller.setSearchQuery,
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            labelText: 'Search tasks...',
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                selected: state.statusFilter == TaskStatusFilter.all,
                label: const Text('All Tasks'),
                onSelected: (_) => controller.setStatusFilter(TaskStatusFilter.all),
              ),
              const SizedBox(width: 8),
              FilterChip(
                selected: state.statusFilter == TaskStatusFilter.pending,
                label: const Text('Pending'),
                onSelected: (_) => controller.setStatusFilter(TaskStatusFilter.pending),
              ),
              const SizedBox(width: 8),
              FilterChip(
                selected: state.statusFilter == TaskStatusFilter.completed,
                label: const Text('Completed'),
                onSelected: (_) => controller.setStatusFilter(TaskStatusFilter.completed),
              ),
              const SizedBox(width: 8),
              ActionChip(
                avatar: Icon(
                  state.sortDescending
                      ? Icons.sort_rounded
                      : Icons.swap_vert_rounded,
                ),
                label: Text(
                  state.sortDescending
                      ? 'Deadline: Soonest First'
                      : 'Deadline: Latest First',
                ),
                onPressed: controller.toggleSortDirection,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
