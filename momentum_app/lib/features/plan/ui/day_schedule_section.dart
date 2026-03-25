import 'package:flutter/material.dart';
import 'package:momentum_app/data/models/task.dart';

class DayScheduleSection extends StatelessWidget {
  final String title;
  final DateTime? targetDate;
  final List<Task> tasks;
  final void Function(Task task) onTaskTap;
  final void Function(Task task) onMoveTap;
  final Future<bool?> Function(Task task)? onDeleteTap;
  final Future<void> Function(Task task, DateTime? targetDate)? onTaskDropped;
  final bool Function(Task task, DateTime? targetDate)? canAcceptDrop;
  final VoidCallback? onDragStarted;
  final VoidCallback? onDragEnded;
  final void Function(Offset globalPosition)? onDragUpdate;
  final String? emptyMessage;
  final String? dropMessage;

  const DayScheduleSection({
    super.key,
    required this.title,
    required this.targetDate,
    required this.tasks,
    required this.onTaskTap,
    required this.onMoveTap,
    this.onDeleteTap,
    this.onTaskDropped,
    this.canAcceptDrop,
    this.onDragStarted,
    this.onDragEnded,
    this.onDragUpdate,
    this.emptyMessage,
    this.dropMessage,
  });

  List<Task> _sortedTasks(List<Task> items) {
    final sorted = [...items];
    sorted.sort((a, b) {
      final aDate = a.date;
      final bDate = b.date;

      if (aDate != null && bDate != null) {
        final byDate = aDate.compareTo(bDate);
        if (byDate != 0) return byDate;
      }

      final aStart = a.startTime;
      final bStart = b.startTime;

      if (aStart != null && bStart != null) {
        final byTime = aStart.compareTo(bStart);
        if (byTime != 0) return byTime;
      } else if (aStart != null) {
        return -1;
      } else if (bStart != null) {
        return 1;
      }

      final byPriority = a.priority.compareTo(b.priority);
      if (byPriority != 0) return byPriority;

      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final sortedTasks = _sortedTasks(tasks);

    return DragTarget<Task>(
      onWillAcceptWithDetails: (details) {
        if (canAcceptDrop == null) return false;
        return canAcceptDrop!(details.data, targetDate);
      },
      onAcceptWithDetails: (details) async {
        if (onTaskDropped == null) return;
        await onTaskDropped!(details.data, targetDate);
      },
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: isHovering ? Colors.white.withValues(alpha: 0.04) : null,
            border: Border.all(
              color: isHovering ? Colors.white24 : Colors.transparent,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              if (sortedTasks.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    isHovering
                        ? (dropMessage ?? 'Drop task here')
                        : (emptyMessage ?? 'Nothing here yet'),
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ...sortedTasks.map(
                (task) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: LongPressDraggable<Task>(
                    data: task,
                    onDragStarted: onDragStarted,
                    onDragEnd: (_) => onDragEnded?.call(),
                    onDraggableCanceled: (_, __) => onDragEnded?.call(),
                    onDragCompleted: () => onDragEnded?.call(),
                    onDragUpdate: (details) {
                      onDragUpdate?.call(details.globalPosition);
                    },
                    feedback: Material(
                      color: Colors.transparent,
                      child: SizedBox(
                        width: 320,
                        child: Opacity(
                          opacity: 0.95,
                          child: _TaskCard(
                            task: task,
                            onTap: () {},
                            onMoveTap: () {},
                          ),
                        ),
                      ),
                    ),
                    childWhenDragging: Opacity(
                      opacity: 0.35,
                      child: _buildTaskCard(task),
                    ),
                    child: _buildTaskCard(task),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTaskCard(Task task) {
    final card = _TaskCard(
      task: task,
      onTap: () => onTaskTap(task),
      onMoveTap: () => onMoveTap(task),
    );

    if (onDeleteTap == null) {
      return card;
    }

    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => onDeleteTap!(task),
      background: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(
          Icons.delete_outline,
          color: Colors.white,
        ),
      ),
      child: card,
    );
  }
}

class _TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback onTap;
  final VoidCallback onMoveTap;

  const _TaskCard({
    required this.task,
    required this.onTap,
    required this.onMoveTap,
  });

  String _formatTime(DateTime value) {
    final hour =
        value.hour > 12 ? value.hour - 12 : value.hour == 0 ? 12 : value.hour;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String? _timeRange() {
    if (task.startTime == null && task.endTime == null) return null;

    if (task.startTime != null && task.endTime != null) {
      return '${_formatTime(task.startTime!)} - ${_formatTime(task.endTime!)}';
    }

    return _formatTime(task.startTime!);
  }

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

  bool _looksRecurring(String title) {
    final lower = title.toLowerCase();
    return lower.contains('session ') ||
        lower.contains('paycheck') ||
        lower.contains('weekly') ||
        lower.contains('every ') ||
        lower.contains('recurring');
  }

  @override
  Widget build(BuildContext context) {
    final time = _timeRange();
    final recurring = _looksRecurring(task.title);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade900,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (time != null)
              SizedBox(
                width: 100,
                child: Text(
                  time,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(task.title),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Badge(label: '${task.duration}m'),
                      _Badge(label: _priorityLabel(task.priority)),
                      _Badge(label: task.isHeavy ? 'Heavy' : 'Light'),
                      if (recurring) const _Badge(label: 'Recurring'),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onMoveTap,
              icon: const Icon(Icons.drive_file_move_outline),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;

  const _Badge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label),
    );
  }
}