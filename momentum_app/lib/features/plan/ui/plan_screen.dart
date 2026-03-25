import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:momentum_app/core/utils/app_date_utils.dart';
import 'package:momentum_app/data/models/task.dart';
import 'package:momentum_app/features/today/state/today_providers.dart';

class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}/${date.year}';
  }

  String _sectionLabel(DateTime date) {
    final today = AppDateUtils.dateOnly(DateTime.now());
    final tomorrow = today.add(const Duration(days: 1));

    if (AppDateUtils.isSameDate(date, today)) return 'Today';
    if (AppDateUtils.isSameDate(date, tomorrow)) return 'Tomorrow';

    final difference = date.difference(today).inDays;
    if (difference <= 7) return 'This Week';

    return _formatDate(date);
  }

  String _formatTime(DateTime value) {
    final hour =
        value.hour > 12 ? value.hour - 12 : value.hour == 0 ? 12 : value.hour;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String? _timeLabel(Task task) {
    if (task.startTime == null && task.endTime == null) return null;

    if (task.startTime != null && task.endTime != null) {
      return '${_formatTime(task.startTime!)} - ${_formatTime(task.endTime!)}';
    }

    if (task.startTime != null) {
      return _formatTime(task.startTime!);
    }

    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allTasks = ref.watch(todayTasksProvider);

    final scheduledTasks = allTasks.where((task) => task.date != null).toList()
      ..sort((a, b) {
        final dateCompare = a.date!.compareTo(b.date!);
        if (dateCompare != 0) return dateCompare;

        if (a.startTime != null && b.startTime != null) {
          return a.startTime!.compareTo(b.startTime!);
        }
        if (a.startTime != null) return -1;
        if (b.startTime != null) return 1;

        return a.priority.compareTo(b.priority);
      });

    final grouped = <String, List<Task>>{};
    for (final task in scheduledTasks) {
      final key = _sectionLabel(task.date!);
      grouped.putIfAbsent(key, () => []).add(task);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          'Plan',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/ai-assistant'),
            icon: const Icon(Icons.auto_awesome),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF6C63FF),
                  Color(0xFF8E7CFF),
                ],
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.25),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Upcoming schedule',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Use AI chat to type messy thoughts. This page is now your clean future view.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF4E46D6),
                  ),
                  onPressed: () => context.push('/ai-assistant'),
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Open AI planner'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (grouped.isEmpty)
            const _EmptyStateCard(
              title: 'No upcoming scheduled tasks',
              subtitle:
                  'Ask the AI assistant to plan your day or week, and your future tasks will show up here.',
            )
          else
            ...grouped.entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.key,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...entry.value.map(
                      (task) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _UpcomingTaskCard(
                          task: task,
                          timeLabel: _timeLabel(task),
                          onTap: () {
                            context.push(
                              '/edit-task',
                              extra: {
                                'taskId': task.id,
                                'title': task.title,
                                'duration': task.duration,
                                'date': task.date,
                                'startTime': task.startTime,
                                'endTime': task.endTime,
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _UpcomingTaskCard extends StatelessWidget {
  const _UpcomingTaskCard({
    required this.task,
    required this.timeLabel,
    required this.onTap,
  });

  final Task task;
  final String? timeLabel;
  final VoidCallback onTap;

  Color _priorityColor(int priority) {
    switch (priority) {
      case 1:
        return const Color(0xFFFF8A65);
      case 2:
        return const Color(0xFFFFD54F);
      default:
        return const Color(0xFF81C784);
    }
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

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 56,
              decoration: BoxDecoration(
                color: _priorityColor(task.priority),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (timeLabel != null) _Pill(label: timeLabel!),
                      _Pill(label: '${task.duration}m'),
                      _Pill(
                        label: _priorityLabel(task.priority),
                        accent: _priorityColor(task.priority),
                      ),
                      _Pill(label: task.isHeavy ? 'Heavy' : 'Light'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.arrow_forward_ios, size: 16),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    this.accent,
  });

  final String label;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: (accent ?? Colors.white).withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: accent ?? Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              color: Colors.white70,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}