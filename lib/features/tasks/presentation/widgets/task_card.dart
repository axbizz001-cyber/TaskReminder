import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/task.dart';

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    required this.onToggleCompletion,
    required this.onDelete,
  });

  final Task task;
  final VoidCallback onTap;
  final VoidCallback onToggleCompletion;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final isOverdue = !task.isCompleted &&
        task.dueDate != null &&
        task.dueDate!.isBefore(DateTime.now());

    String? dueText;
    if (task.dueDate != null) {
      dueText = DateFormat('MMM d, y • h:mm a').format(task.dueDate!.toLocal());
    }

    String? remindText;
    if (task.remindAt != null && !task.isCompleted) {
      remindText = DateFormat('h:mm a').format(task.remindAt!.toLocal());
    }

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Custom checkbox/circle toggle
              IconButton(
                tooltip: task.isCompleted ? 'Mark pending' : 'Mark completed',
                onPressed: onToggleCompletion,
                icon: Icon(
                  task.isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: task.isCompleted
                      ? colorScheme.secondary
                      : isOverdue
                          ? colorScheme.error
                          : colorScheme.primary,
                  size: 26,
                ),
              ),
              const SizedBox(width: 4),
              // Task details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        decoration: task.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                        color: task.isCompleted
                            ? colorScheme.onSurfaceVariant.withOpacity(0.6)
                            : colorScheme.onSurface,
                      ),
                    ),
                    if (task.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        task.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: task.isCompleted
                              ? colorScheme.onSurfaceVariant.withOpacity(0.5)
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    // Badges row
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (task.isCompleted)
                          _Badge(
                            icon: Icons.done_all_rounded,
                            label: 'Completed',
                            backgroundColor: colorScheme.secondary.withOpacity(0.08),
                            foregroundColor: colorScheme.secondary,
                          )
                        else if (isOverdue)
                          _Badge(
                            icon: Icons.error_outline_rounded,
                            label: 'Overdue',
                            backgroundColor: colorScheme.error.withOpacity(0.08),
                            foregroundColor: colorScheme.error,
                          ),
                        if (dueText != null)
                          _Badge(
                            icon: Icons.calendar_today_rounded,
                            label: dueText,
                            backgroundColor: colorScheme.primary.withOpacity(0.05),
                            foregroundColor: colorScheme.primary,
                          ),
                        if (remindText != null)
                          _Badge(
                            icon: Icons.notifications_active_rounded,
                            label: 'Remind: $remindText',
                            backgroundColor: Colors.amber.withOpacity(0.1),
                            foregroundColor: Colors.amber.shade800,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Delete action
              IconButton(
                tooltip: 'Delete task',
                onPressed: onDelete,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: colorScheme.error.withOpacity(0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: foregroundColor),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: foregroundColor,
            ),
          ),
        ],
      ),
    );
  }
}
