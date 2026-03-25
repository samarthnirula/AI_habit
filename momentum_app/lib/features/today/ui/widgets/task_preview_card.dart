import 'package:flutter/material.dart';
import 'package:momentum_app/app/theme/colors.dart';
import 'package:momentum_app/app/theme/typography.dart';
import 'package:momentum_app/core/utils/app_date_utils.dart';
import 'package:momentum_app/data/models/task.dart';

class TaskPreviewCard extends StatelessWidget {
  final Task task;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onEditTap;
  final Future<bool?> Function()? onDismissed;

  const TaskPreviewCard({
    super.key,
    required this.task,
    required this.onTap,
    required this.onLongPress,
    required this.onEditTap,
    this.onDismissed,
  });

  String _priorityLabel(int priority) {
    switch (priority) {
      case 1:
        return 'High';
      case 2:
        return 'Medium';
      default:
        return 'Low';
    }
  }

  String _formatTime(DateTime value) {
    final hour = value.hour == 0
        ? 12
        : value.hour > 12
            ? value.hour - 12
            : value.hour;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String? _timeRangeLabel() {
    if (task.startTime == null || task.endTime == null) {
      return null;
    }
    return '${_formatTime(task.startTime!)} - ${_formatTime(task.endTime!)}';
  }

  @override
  Widget build(BuildContext context) {
    final isToday = task.date != null &&
        AppDateUtils.isSameDate(task.date!, DateTime.now());

    final timeLabel = _timeRangeLabel();

    final card = InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              task.completed ? Icons.check_circle : Icons.radio_button_unchecked,
              color: task.completed ? AppColors.primary : AppColors.secondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: AppTypography.bodyLarge.copyWith(
                      decoration:
                          task.completed ? TextDecoration.lineThrough : null,
                      color: task.completed
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _TaskBadge(label: AppDateUtils.shortDateLabel(task.date)),
                      if (timeLabel != null) _TaskBadge(label: timeLabel),
                      _TaskBadge(label: '${task.duration}m'),
                      _TaskBadge(label: task.isHeavy ? 'Heavy' : 'Light'),
                      _TaskBadge(label: _priorityLabel(task.priority)),
                      _TaskBadge(
                        label: task.source == 'planned' ? 'Planned' : 'Manual',
                      ),
                      if (!task.completed && isToday)
                        const _TaskBadge(label: 'Active'),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onEditTap,
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
        ),
      ),
    );

    if (onDismissed == null) {
      return card;
    }

    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => onDismissed!(),
      background: Container(
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(
          Icons.delete_outline,
          color: Colors.white,
        ),
      ),
      child: card,
    );
  }
}

class _TaskBadge extends StatelessWidget {
  final String label;

  const _TaskBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.bodyMedium,
      ),
    );
  }
}