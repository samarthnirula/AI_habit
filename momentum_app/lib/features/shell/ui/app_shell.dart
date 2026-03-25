import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:momentum_app/features/plan/ui/plan_screen.dart';
import 'package:momentum_app/features/progress/ui/progress_screen.dart';
import 'package:momentum_app/features/today/ui/today.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  int _currentIndex(String location) {
    if (location.startsWith('/plan')) return 1;
    if (location.startsWith('/progress')) return 2;
    return 0;
  }

  Widget _buildScreen(String location) {
    if (location.startsWith('/plan')) {
      return const PlanScreen();
    }

    if (location.startsWith('/progress')) {
      return const ProgressScreen();
    }

    return const TodayScreen();
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/today');
        break;
      case 1:
        context.go('/plan');
        break;
      case 2:
        context.go('/progress');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    final currentIndex = _currentIndex(location);

    return Scaffold(
      extendBody: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF171830),
              Color(0xFF121424),
              Color(0xFF0E101D),
            ],
          ),
        ),
        child: _buildScreen(location),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: NavigationBar(
            height: 74,
            backgroundColor: const Color(0xFF1A1C33),
            indicatorColor: Colors.white.withValues(alpha: 0.12),
            selectedIndex: currentIndex,
            onDestinationSelected: (index) => _onTap(context, index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.today_outlined),
                selectedIcon: Icon(Icons.today),
                label: 'Today',
              ),
              NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon: Icon(Icons.auto_awesome),
                label: 'Plan',
              ),
              NavigationDestination(
                icon: Icon(Icons.show_chart_outlined),
                selectedIcon: Icon(Icons.show_chart),
                label: 'Progress',
              ),
            ],
          ),
        ),
      ),
    );
  }
}