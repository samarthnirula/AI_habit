import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/utils/app_date_utils.dart';
import 'package:momentum_app/features/today/state/planner_insights_provider.dart';
import 'package:momentum_app/features/today/state/today_habits_provider.dart';
import 'package:momentum_app/features/today/state/today_providers.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  String _badgeFromScore(int score) {
    if (score >= 90) return 'Unstoppable';
    if (score >= 75) return 'On Fire';
    if (score >= 60) return 'Strong';
    if (score >= 40) return 'Building';
    return 'Starting';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(todayTasksProvider);
    final habits = ref.watch(todayHabitsProvider);
    final insights = ref.watch(plannerInsightsProvider);
    final today = AppDateUtils.dateOnly(DateTime.now());

    final completedTasks = tasks.where((t) => t.completed).length;
    final totalTasks = tasks.length;
    final completedToday = tasks.where((t) {
      if (t.date == null) return false;
      return AppDateUtils.isSameDate(t.date!, today) && t.completed;
    }).length;

    final completedHabits = habits.where((h) => h.completedToday).length;
    final totalHabits = habits.length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Progress',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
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
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.24),
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your momentum',
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.white70,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${insights.momentumScore}',
                  style: const TextStyle(
                    fontSize: 46,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _badgeFromScore(insights.momentumScore),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'Streak',
                  value: '${insights.streak}',
                  subtitle: 'active days',
                  icon: Icons.local_fire_department,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: 'Today',
                  value: '$completedToday',
                  subtitle: 'tasks done',
                  icon: Icons.check_circle_outline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  title: 'Tasks',
                  value: '$completedTasks / $totalTasks',
                  subtitle: 'completed overall',
                  icon: Icons.task_alt,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(
                  title: 'Habits',
                  value: '$completedHabits / $totalHabits',
                  subtitle: 'done today',
                  icon: Icons.bolt,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Consistency snapshot',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          _ProgressMessageCard(
            title: 'What this means',
            message: insights.momentumScore >= 80
                ? 'You are in a strong zone right now. Keep protecting your momentum.'
                : insights.momentumScore >= 55
                    ? 'You are building nicely. A few more completions will make the day feel great.'
                    : 'The day can still turn around fast. Start with one easy win.',
          ),
          const SizedBox(height: 12),
          _ProgressMessageCard(
            title: 'Best next move',
            message: insights.focusTask != null
                ? 'Complete "${insights.focusTask!.title}" next to lift your score quickly.'
                : 'Add one meaningful task or habit to give today a stronger shape.',
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressMessageCard extends StatelessWidget {
  const _ProgressMessageCard({
    required this.title,
    required this.message,
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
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
            message,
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