import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:momentum_app/app/theme/typography.dart';
import 'package:momentum_app/core/widgets/primary_button.dart';

class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Text(
                'Plan your week in 30 seconds.',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 12),
              const Text(
                'AI-powered planning for people who feel overwhelmed by traditional to-do lists.',
                style: AppTypography.bodyMedium,
              ),
              const Spacer(),
              PrimaryButton(
                label: 'Continue',
                onPressed: () => context.go('/today'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}