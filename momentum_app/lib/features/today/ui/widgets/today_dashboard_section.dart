import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/data/models/task.dart';
import 'package:momentum_app/features/today/state/planner_insights_provider.dart';
import 'package:momentum_app/features/today/state/today_providers.dart';

class TodayDashboardSection extends ConsumerWidget {
  const TodayDashboardSection({super.key});

  String _momentumBadge(int score) {
    if (score >= 90) return 'Unstoppable';
    if (score >= 75) return 'On Fire';
    if (score >= 60) return 'Strong';
    if (score >= 40) return 'Building';
    return 'Starting';
  }

  Color _workloadColor(String label) {
    switch (label.toLowerCase()) {
      case 'light':
        return const Color(0xFF4FC3F7);
      case 'balanced':
        return const Color(0xFF66BB6A);
      case 'heavy':
        return const Color(0xFFFFB74D);
      default:
        return Colors.white;
    }
  }

  String _encouragement(PlannerInsights insights) {
    if (insights.momentumScore >= 85) {
      return 'You are doing incredibly well today. Keep the streak alive.';
    }
    if (insights.momentumScore >= 65) {
      return 'Nice momentum. One more solid push will make today feel great.';
    }
    if (insights.overdueTasks.isNotEmpty) {
      return 'A small reset helps. Clear one overdue task and momentum comes back fast.';
    }
    return 'Start with one small win. Momentum builds quicker than motivation.';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insights = ref.watch(plannerInsightsProvider);
    final badge = _momentumBadge(insights.momentumScore);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HeroMomentumCard(
          workloadLabel: insights.workloadLabel,
          workloadColor: _workloadColor(insights.workloadLabel),
          streak: insights.streak,
          momentumScore: insights.momentumScore,
          encouragement: _encouragement(insights),
          badge: badge,
        ),
        const SizedBox(height: 18),
        _TodayFocusCard(task: insights.focusTask),
        if (insights.suggestions.isNotEmpty) ...[
          const SizedBox(height: 22),
          const Text(
            'Quick suggestions',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          ...insights.suggestions.map(
            (suggestion) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _SuggestionCard(
                title: suggestion.title,
                subtitle: suggestion.subtitle,
                onAccept: () async {
                  await ref.read(todayTasksProvider.notifier).applySuggestedReschedule(
                        taskId: suggestion.taskId,
                        targetDate: suggestion.targetDate,
                      );
                },
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _HeroMomentumCard extends StatelessWidget {
  const _HeroMomentumCard({
    required this.workloadLabel,
    required this.workloadColor,
    required this.streak,
    required this.momentumScore,
    required this.encouragement,
    required this.badge,
  });

  final String workloadLabel;
  final Color workloadColor;
  final int streak;
  final int momentumScore;
  final String encouragement;
  final String badge;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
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
            color: const Color(0xFF6C63FF).withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Momentum',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white70,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$momentumScore',
                  style: const TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
              ),
              _BadgePill(label: badge),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            encouragement,
            style: const TextStyle(
              color: Colors.white,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  icon: Icons.local_fire_department,
                  label: 'Streak',
                  value: '$streak days',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStat(
                  icon: Icons.bolt,
                  label: 'Workload',
                  value: workloadLabel,
                  valueColor: workloadColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: valueColor ?? Colors.white,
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

class _TodayFocusCard extends StatelessWidget {
  const _TodayFocusCard({
    required this.task,
  });

  final Task? task;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.track_changes),
              SizedBox(width: 8),
              Text(
                'Today’s focus',
                style: TextStyle(
                  fontSize: 15,
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            task?.title ?? 'You’re in a good spot — no urgent focus task.',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              height: 1.08,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            task == null
                ? 'Use this extra space to stay light and consistent.'
                : '${task!.duration} min • priority ${task!.priority}',
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.title,
    required this.subtitle,
    required this.onAccept,
  });

  final String title;
  final String subtitle;
  final Future<void> Function() onAccept;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFF6C63FF).withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.auto_awesome),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white70,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6C63FF),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: onAccept,
            child: const Text('Accept'),
          ),
        ],
      ),
    );
  }
}

class _BadgePill extends StatelessWidget {
  const _BadgePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}