import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:momentum_app/core/utils/app_date_utils.dart';
import 'package:momentum_app/data/models/task.dart';
import 'package:momentum_app/features/today/state/planner_insights_provider.dart';
import 'package:momentum_app/features/today/state/today_habits_provider.dart';
import 'package:momentum_app/features/today/state/today_providers.dart';
import 'package:momentum_app/features/today/ui/widgets/today_dashboard_section.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key});

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  String? _celebrationText;
  IconData _celebrationIcon = Icons.celebration;
  bool _showCelebration = false;

  String _formatTime(DateTime value) {
    final hour =
        value.hour > 12 ? value.hour - 12 : value.hour == 0 ? 12 : value.hour;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String? _timeLabel(Task task) {
    if (task.startTime == null && task.endTime == null) {
      return null;
    }

    if (task.startTime != null && task.endTime != null) {
      return '${_formatTime(task.startTime!)} - ${_formatTime(task.endTime!)}';
    }

    if (task.startTime != null) {
      return _formatTime(task.startTime!);
    }

    return null;
  }

  Future<void> _playCelebration({
    required String text,
    required IconData icon,
  }) async {
    HapticFeedback.mediumImpact();

    if (!mounted) return;
    setState(() {
      _celebrationText = text;
      _celebrationIcon = icon;
      _showCelebration = true;
    });

    await Future.delayed(const Duration(milliseconds: 1300));

    if (!mounted) return;
    setState(() {
      _showCelebration = false;
    });

    await Future.delayed(const Duration(milliseconds: 250));

    if (!mounted) return;
    setState(() {
      _celebrationText = null;
    });
  }

  Future<void> _handleTaskToggle(Task task) async {
    final completedNow =
        await ref.read(todayTasksProvider.notifier).toggleTask(task.id);

    if (!completedNow) return;

    final insights = ref.read(plannerInsightsProvider);

    String text = 'Nice work!';
    if (insights.streak >= 7) {
      text = 'Amazing — your streak is on fire!';
    } else if (task.isHeavy) {
      text = 'Huge win — heavy task completed!';
    } else if (insights.momentumScore >= 80) {
      text = 'You are building serious momentum!';
    } else {
      text = 'Task completed!';
    }

    await _playCelebration(
      text: text,
      icon: Icons.auto_awesome,
    );
  }

  Future<void> _handleHabitToggle(TodayHabit habit) async {
    final completedNow =
        await ref.read(todayHabitsProvider.notifier).toggleHabit(habit.id);

    if (!completedNow) return;

    String text = 'Habit complete!';
    if (habit.streak + 1 >= 7) {
      text = 'Streak unlocked — keep going!';
    } else {
      text = 'Nice consistency!';
    }

    await _playCelebration(
      text: text,
      icon: Icons.local_fire_department,
    );
  }

  @override
  Widget build(BuildContext context) {
    final allTasks = ref.watch(todayTasksProvider);
    final habits = ref.watch(todayHabitsProvider);
    final today = AppDateUtils.dateOnly(DateTime.now());

    final todayTasks = allTasks.where((task) {
      if (task.date == null) return false;
      return AppDateUtils.isSameDate(task.date!, today);
    }).toList()
      ..sort((a, b) {
        if (a.startTime != null && b.startTime != null) {
          return a.startTime!.compareTo(b.startTime!);
        }
        if (a.startTime != null) return -1;
        if (b.startTime != null) return 1;
        return a.priority.compareTo(b.priority);
      });

    final inboxTasks = allTasks.where((task) => task.date == null).toList()
      ..sort((a, b) => a.priority.compareTo(b.priority));

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Momentum',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            onPressed: () => context.push('/ai-assistant'),
            icon: const Icon(Icons.auto_awesome),
          ),
          IconButton(
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        onPressed: () {
          context.push(
            '/edit-task',
            extra: {
              'taskId': null,
              'title': null,
              'duration': null,
              'date': null,
              'startTime': null,
              'endTime': null,
            },
          );
        },
        child: const Icon(Icons.add),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
            children: [
              const TodayDashboardSection(),
              const SizedBox(height: 26),
              const _SectionHeader(
                title: 'Today’s tasks',
                subtitle: 'What matters most right now',
              ),
              const SizedBox(height: 12),
              if (todayTasks.isEmpty)
                const _EmptyStateCard(
                  title: 'Nothing scheduled yet',
                  subtitle:
                      'Your day looks open. Add a task or ask AI to plan it.',
                )
              else
                ...todayTasks.map(
                  (task) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Dismissible(
                      key: ValueKey(task.id),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (_) async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) {
                            return AlertDialog(
                              title: const Text('Delete task?'),
                              content: Text('Remove "${task.title}"?'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, true),
                                  child: const Text('Delete'),
                                ),
                              ],
                            );
                          },
                        );

                        if (confirm == true) {
                          await ref
                              .read(todayTasksProvider.notifier)
                              .deleteTask(task.id);
                          return true;
                        }

                        return false;
                      },
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.delete_outline,
                          color: Colors.white,
                        ),
                      ),
                      child: _TodayTaskCard(
                        task: task,
                        timeLabel: _timeLabel(task),
                        onToggle: () => _handleTaskToggle(task),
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
                ),
              const SizedBox(height: 28),
              _SectionHeader(
                title: 'Inbox',
                subtitle: 'Ideas and tasks waiting to be scheduled',
                trailing: inboxTasks.isEmpty
                    ? null
                    : TextButton(
                        onPressed: () async {
                          final moved = await ref
                              .read(todayTasksProvider.notifier)
                              .scheduleInboxTasks();

                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Scheduled $moved inbox task${moved == 1 ? '' : 's'}',
                              ),
                            ),
                          );
                        },
                        child: const Text('Auto-schedule'),
                      ),
              ),
              const SizedBox(height: 12),
              if (inboxTasks.isEmpty)
                const _EmptyStateCard(
                  title: 'Inbox is clear',
                  subtitle:
                      'Nice. New brain-dump tasks will appear here first.',
                )
              else
                ...inboxTasks.map(
                  (task) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Dismissible(
                      key: ValueKey('inbox_${task.id}'),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (_) async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (context) {
                            return AlertDialog(
                              title: const Text('Delete task?'),
                              content: Text('Remove "${task.title}"?'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, true),
                                  child: const Text('Delete'),
                                ),
                              ],
                            );
                          },
                        );

                        if (confirm == true) {
                          await ref
                              .read(todayTasksProvider.notifier)
                              .deleteTask(task.id);
                          return true;
                        }

                        return false;
                      },
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.delete_outline,
                          color: Colors.white,
                        ),
                      ),
                      child: _TodayTaskCard(
                        task: task,
                        timeLabel: _timeLabel(task),
                        onToggle: () => _handleTaskToggle(task),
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
                ),
              const SizedBox(height: 28),
              const _SectionHeader(
                title: 'Habits',
                subtitle: 'Small wins that build consistency',
              ),
              const SizedBox(height: 12),
              if (habits.isEmpty)
                const _EmptyStateCard(
                  title: 'No habits yet',
                  subtitle:
                      'Add a few simple habits to build daily momentum.',
                )
              else
                ...habits.map(
                  (habit) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _HabitCard(
                      habit: habit,
                      onToggle: () => _handleHabitToggle(habit),
                    ),
                  ),
                ),
            ],
          ),
          IgnorePointer(
            ignoring: true,
            child: AnimatedOpacity(
              opacity: _showCelebration ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              child: Center(
                child: AnimatedScale(
                  scale: _showCelebration ? 1 : 0.86,
                  duration: const Duration(milliseconds: 220),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 28),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF6C63FF),
                          Color(0xFF8E7CFF),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF6C63FF).withValues(alpha: 0.26),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(_celebrationIcon),
                        ),
                        const SizedBox(width: 14),
                        Flexible(
                          child: Text(
                            _celebrationText ?? '',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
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
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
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

class _TodayTaskCard extends StatelessWidget {
  const _TodayTaskCard({
    required this.task,
    required this.timeLabel,
    required this.onToggle,
    required this.onTap,
  });

  final Task task;
  final String? timeLabel;
  final VoidCallback onToggle;
  final VoidCallback onTap;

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

  @override
  Widget build(BuildContext context) {
    final completedStyle = task.completed
        ? const TextStyle(
            decoration: TextDecoration.lineThrough,
            color: Colors.white54,
          )
        : const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: task.completed
              ? Colors.white.withValues(alpha: 0.04)
              : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: task.completed
                ? Colors.white.withValues(alpha: 0.06)
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(task.title, style: completedStyle),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (timeLabel != null) _Badge(label: timeLabel!),
                      _Badge(label: '${task.duration}m'),
                      _Badge(
                        label: _priorityLabel(task.priority),
                        accent: _priorityColor(task.priority),
                      ),
                      _Badge(label: task.isHeavy ? 'Heavy' : 'Light'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Checkbox(
              value: task.completed,
              onChanged: (_) => onToggle(),
              activeColor: const Color(0xFF6C63FF),
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.onToggle,
  });

  final TodayHabit habit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: habit.completedToday
            ? Colors.white.withValues(alpha: 0.04)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: habit.completedToday
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Row(
        children: [
          _Badge(
            label: '${habit.streak} day streak',
            accent: const Color(0xFFFFB74D),
            icon: Icons.local_fire_department,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              habit.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Checkbox(
            value: habit.completedToday,
            onChanged: (_) => onToggle(),
            activeColor: const Color(0xFF6C63FF),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    this.accent,
    this.icon,
  });

  final String label;
  final Color? accent;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: (accent ?? Colors.white).withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: accent ?? Colors.white),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: accent ?? Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}