import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:momentum_app/features/ai/ui/ai_assistant_screen.dart';
import 'package:momentum_app/features/plan/ui/plan_screen.dart';
import 'package:momentum_app/features/progress/ui/progress_screen.dart';
import 'package:momentum_app/features/personalization/ui/personalization_onboarding_screen.dart';
import 'package:momentum_app/features/personalization/ui/personalization_screen.dart';
import 'package:momentum_app/features/settings/ui/settings_screen.dart';
import 'package:momentum_app/features/shell/ui/app_shell.dart';
import 'package:momentum_app/features/startup/ui/startup_screen.dart';
import 'package:momentum_app/features/startup/ui/welcome_screen.dart';
import 'package:momentum_app/features/subscription/ui/subscription_screen.dart';
import 'package:momentum_app/features/tasks/ui/task_form_screen.dart';

NoTransitionPage<void> _page(Widget child) {
  return NoTransitionPage<void>(child: child);
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/startup',
  overridePlatformDefaultLocation: true,
  routes: [
    GoRoute(
      path: '/startup',
      pageBuilder: (context, state) => _page(const StartupScreen()),
    ),
    GoRoute(
      path: '/welcome',
      pageBuilder: (context, state) => _page(const WelcomeScreen()),
    ),
    GoRoute(
      path: '/',
      pageBuilder: (context, state) => _page(const AppShell()),
    ),
    GoRoute(
      path: '/today',
      pageBuilder: (context, state) => _page(const AppShell()),
    ),
    GoRoute(
      path: '/plan',
      pageBuilder: (context, state) => _page(const AppShell()),
    ),
    GoRoute(
      path: '/progress',
      pageBuilder: (context, state) => _page(const AppShell()),
    ),
    GoRoute(
      path: '/settings',
      pageBuilder: (context, state) => _page(const SettingsScreen()),
    ),
    GoRoute(
      path: '/subscription',
      pageBuilder: (context, state) => _page(const SubscriptionScreen()),
    ),
    GoRoute(
      path: '/ai-assistant',
      pageBuilder: (context, state) => _page(const AiAssistantScreen()),
    ),
    GoRoute(
      path: '/personalization',
      pageBuilder: (context, state) => _page(const PersonalizationScreen()),
    ),
    GoRoute(
      path: '/personalization-onboarding',
      pageBuilder: (context, state) =>
          _page(const PersonalizationOnboardingScreen()),
    ),
    GoRoute(
      path: '/task-form',
      pageBuilder: (context, state) => _page(const TaskFormScreen()),
    ),
    GoRoute(
      path: '/edit-task',
      pageBuilder: (context, state) {
        final rawExtra = state.extra;
        final extra =
            rawExtra is Map<String, dynamic> ? rawExtra : <String, dynamic>{};

        return _page(
          TaskFormScreen(
            taskId: extra['taskId'] as String?,
            initialTitle: extra['title'] as String?,
            initialDuration: extra['duration'] as int?,
            initialDate: extra['date'] as DateTime?,
            initialStartTime: extra['startTime'] as DateTime?,
            initialEndTime: extra['endTime'] as DateTime?,
          ),
        );
      },
    ),
  ],
);