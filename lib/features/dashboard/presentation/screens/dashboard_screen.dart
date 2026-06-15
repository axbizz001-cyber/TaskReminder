import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/app_failure.dart';
import '../../../../shared/widgets/app_error_view.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/skeleton_loader.dart';
import '../../../tasks/domain/entities/task.dart';
import '../../../tasks/presentation/providers/tasks_providers.dart';
import '../widgets/dashboard_stat_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tasksControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard')),
      body: state.when(
        loading: () => const SkeletonLoader(itemCount: 4),
        error: (_, __) => AppErrorView(
          message: AppFailure.load.message,
          onRetry: () => ref.read(tasksControllerProvider.notifier).load(),
        ),
        data: (tasksState) => _DashboardContent(state: tasksState),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.state});

  final TasksState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (state.tasks.isEmpty) {
      return const EmptyState(
        icon: Icons.checklist_rtl_rounded,
        title: 'Your Dashboard is Empty',
        message: 'Create some tasks with deadlines to populate your dashboard!',
      );
    }

    final ratePercent = (state.completionRate * 100).round();
    
    // Get upcoming pending tasks with due dates
    final upcomingTasks = state.tasks
        .where((t) => !t.isCompleted && t.dueDate != null)
        .toList()
      ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
    final displayUpcoming = upcomingTasks.take(3).toList();

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 720;
          return ListView(
            padding: EdgeInsets.all(isWide ? 24 : 16),
            children: [
              GridView.count(
                crossAxisCount: isWide ? 4 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: isWide ? 1.7 : 1.25,
                children: [
                  DashboardStatCard(
                    icon: Icons.assignment_rounded,
                    label: 'Total Tasks',
                    value: '${state.totalTasks}',
                  ),
                  DashboardStatCard(
                    icon: Icons.pending_actions_rounded,
                    label: 'Pending Tasks',
                    value: '${state.pendingTasks}',
                  ),
                  DashboardStatCard(
                    icon: Icons.task_alt_rounded,
                    label: 'Completed Tasks',
                    value: '${state.completedTasks}',
                  ),
                  DashboardStatCard(
                    icon: Icons.donut_large_rounded,
                    label: 'Completion Rate',
                    value: '$ratePercent%',
                  ),
                ],
              ),
              const SizedBox(height: 28),
              
              // Progress Bar Card
              Text('Task Completion Progress', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Overall Progress',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '$ratePercent%',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.secondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: state.completionRate,
                          minHeight: 12,
                          color: colorScheme.secondary,
                          backgroundColor: colorScheme.secondary.withOpacity(0.1),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${state.completedTasks} of ${state.totalTasks} tasks completed',
                        style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Upcoming Deadlines
              Text('Upcoming Deadlines', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              if (displayUpcoming.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.notifications_none_rounded, color: colorScheme.onSurfaceVariant, size: 36),
                          const SizedBox(height: 8),
                          Text(
                            'No upcoming deadlines.',
                            style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Column(
                  children: displayUpcoming.map((task) {
                    final isOverdue = task.dueDate!.isBefore(DateTime.now());
                    final formattedDate = DateFormat('MMM d, y • h:mm a').format(task.dueDate!.toLocal());

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Icon(
                          Icons.alarm_rounded,
                          color: isOverdue ? colorScheme.error : colorScheme.primary,
                        ),
                        title: Text(
                          task.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          isOverdue ? 'Overdue: $formattedDate' : 'Due: $formattedDate',
                          style: TextStyle(
                            color: isOverdue ? colorScheme.error : colorScheme.onSurfaceVariant,
                            fontWeight: isOverdue ? FontWeight.bold : null,
                          ),
                        ),
                        trailing: task.remindAt != null
                            ? Icon(Icons.notifications_active_rounded, color: Colors.amber.shade700, size: 18)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
            ],
          );
        },
      ),
    );
  }
}
