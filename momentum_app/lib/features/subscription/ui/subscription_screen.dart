import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:momentum_app/features/subscription/state/subscription_provider.dart';

class SubscriptionScreen extends ConsumerWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscription = ref.watch(subscriptionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Momentum Pro'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subscription.isPro ? 'You are on Pro' : 'You are on Free',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subscription.isPro
                      ? 'Plan: ${subscription.planName}'
                      : 'Upgrade later to unlock advanced features.',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'What Pro includes',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _PlanFeatureCard(
            title: 'AI planner assistant',
            subtitle: subscription.isPro
                ? 'Available now in your app.'
                : 'Chat-style help for organizing your schedule.',
            actionLabel: subscription.isPro ? 'Open' : null,
            onTap: subscription.isPro
                ? () {
                    context.push('/ai-assistant');
                  }
                : null,
          ),
          const SizedBox(height: 12),
          const _PlanFeatureCard(
            title: 'Voice coach',
            subtitle: 'Coming next — spoken planning and encouragement.',
          ),
          const SizedBox(height: 12),
          const _PlanFeatureCard(
            title: 'Advanced analytics',
            subtitle: 'Deeper productivity insights and weekly reports.',
          ),
          const SizedBox(height: 12),
          const _PlanFeatureCard(
            title: 'Premium customization',
            subtitle: 'More themes, UI styles, and motivation systems.',
          ),
          const SizedBox(height: 28),
          if (!subscription.isPro)
            SizedBox(
              height: 56,
              child: ElevatedButton(
                onPressed: () async {
                  await ref.read(subscriptionProvider.notifier).activatePro();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Local Pro mode enabled. Real billing comes later.',
                      ),
                    ),
                  );
                },
                child: const Text('Unlock Pro (Temporary Test Mode)'),
              ),
            ),
          if (subscription.isPro)
            Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () {
                      context.push('/ai-assistant');
                    },
                    child: const Text('Open AI Assistant'),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 56,
                  child: OutlinedButton(
                    onPressed: () async {
                      await ref
                          .read(subscriptionProvider.notifier)
                          .downgradeToFree();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Returned to Free plan.'),
                        ),
                      );
                    },
                    child: const Text('Switch Back to Free'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _PlanFeatureCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onTap;

  const _PlanFeatureCard({
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.stars_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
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
          if (actionLabel != null && onTap != null)
            TextButton(
              onPressed: onTap,
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}