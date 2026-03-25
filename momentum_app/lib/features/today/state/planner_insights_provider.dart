import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/utils/app_date_utils.dart';
import 'package:momentum_app/data/models/task.dart';
import 'package:momentum_app/features/personalization/state/user_preferences_provider.dart';
import 'package:momentum_app/features/today/state/planner_activity_provider.dart';
import 'package:momentum_app/features/today/state/today_habits_provider.dart';
import 'package:momentum_app/features/today/state/today_providers.dart';

class PlannerSuggestion {
  final String id;
  final String title;
  final String subtitle;
  final String taskId;
  final DateTime targetDate;

  const PlannerSuggestion({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.taskId,
    required this.targetDate,
  });
}

class PlannerInsights {
  final String workloadLabel;
  final int scheduledMinutesToday;
  final int preferredMinutesCap;
  final Task? focusTask;
  final int streak;
  final int momentumScore;
  final List<Task> overdueTasks;
  final List<PlannerSuggestion> suggestions;

  const PlannerInsights({
    required this.workloadLabel,
    required this.scheduledMinutesToday,
    required this.preferredMinutesCap,
    required this.focusTask,
    required this.streak,
    required this.momentumScore,
    required this.overdueTasks,
    required this.suggestions,
  });
}

final plannerInsightsProvider = Provider<PlannerInsights>((ref) {
  final tasks = ref.watch(todayTasksProvider);
  final habits = ref.watch(todayHabitsProvider);
  final prefs = ref.watch(userPreferencesProvider);
  final activityDays = ref.watch(plannerActivityProvider);

  final today = AppDateUtils.dateOnly(DateTime.now());

  final todayTasks = tasks.where((task) {
    if (task.date == null) return false;
    return AppDateUtils.isSameDate(task.date!, today);
  }).toList();

  final overdueTasks = tasks.where((task) {
    if (task.date == null) return false;
    return task.date!.isBefore(today) && !task.completed;
  }).toList();

  final incompleteToday =
      todayTasks.where((task) => !task.completed).toList()..sort((a, b) {
        final byPriority = a.priority.compareTo(b.priority);
        if (byPriority != 0) return byPriority;
        return b.duration.compareTo(a.duration);
      });

  final scheduledMinutesToday =
      todayTasks.fold<int>(0, (sum, task) => sum + task.duration);

  final preferredMinutesCap = prefs.preferredHoursPerDay * 60;

  String workloadLabel;
  final ratio = preferredMinutesCap == 0
      ? 0.0
      : scheduledMinutesToday / preferredMinutesCap;

  if (ratio < 0.45) {
    workloadLabel = 'Light';
  } else if (ratio < 0.95) {
    workloadLabel = 'Balanced';
  } else {
    workloadLabel = 'Heavy';
  }

  Task? focusTask;
  if (overdueTasks.isNotEmpty) {
    overdueTasks.sort((a, b) => a.priority.compareTo(b.priority));
    focusTask = overdueTasks.first;
  } else if (incompleteToday.isNotEmpty) {
    focusTask = incompleteToday.first;
  } else {
    final inboxTasks = tasks.where((t) => t.date == null && !t.completed).toList()
      ..sort((a, b) => a.priority.compareTo(b.priority));
    if (inboxTasks.isNotEmpty) {
      focusTask = inboxTasks.first;
    }
  }

  final streak = ref.read(plannerActivityProvider.notifier).currentStreak();

  final completedTodayCount = todayTasks.where((t) => t.completed).length;
  final totalTodayCount = todayTasks.length;
  final completedHabitCount = habits.where((h) => h.completedToday).length;
  final totalHabitCount = habits.length;

  final taskScore = totalTodayCount == 0
      ? 20
      : ((completedTodayCount / totalTodayCount) * 45).round();

  final habitScore = totalHabitCount == 0
      ? 15
      : ((completedHabitCount / totalHabitCount) * 25).round();

  final streakScore = streak >= 7 ? 20 : ((streak / 7) * 20).round();
  final overduePenalty = overdueTasks.length * 5;

  final momentumScore =
      (taskScore + habitScore + streakScore - overduePenalty).clamp(0, 100);

  final suggestions = <PlannerSuggestion>[];

  if (overdueTasks.isNotEmpty) {
    final overdue = overdueTasks.first;
    final target = today;
    suggestions.add(
      PlannerSuggestion(
        id: 'overdue_${overdue.id}',
        title: 'Reschedule overdue task',
        subtitle: 'Move "${overdue.title}" to today and keep momentum going.',
        taskId: overdue.id,
        targetDate: target,
      ),
    );
  }

  if (workloadLabel == 'Heavy') {
    final movable = incompleteToday
      ..sort((a, b) {
        final byPriority = b.priority.compareTo(a.priority);
        if (byPriority != 0) return byPriority;
        return b.duration.compareTo(a.duration);
      });

    if (movable.isNotEmpty) {
      final task = movable.first;
      suggestions.add(
        PlannerSuggestion(
          id: 'lighten_${task.id}',
          title: 'Lighten today',
          subtitle: 'Move "${task.title}" to tomorrow to reduce overload.',
          taskId: task.id,
          targetDate: today.add(const Duration(days: 1)),
        ),
      );
    }
  }

  if (focusTask == null && activityDays.isNotEmpty) {
    final inboxTasks = tasks.where((t) => t.date == null && !t.completed).toList();
    if (inboxTasks.isNotEmpty) {
      final task = inboxTasks.first;
      suggestions.add(
        PlannerSuggestion(
          id: 'inbox_${task.id}',
          title: 'Give yourself one focus task',
          subtitle: 'Move "${task.title}" to today and create momentum.',
          taskId: task.id,
          targetDate: today,
        ),
      );
    }
  }

  return PlannerInsights(
    workloadLabel: workloadLabel,
    scheduledMinutesToday: scheduledMinutesToday,
    preferredMinutesCap: preferredMinutesCap,
    focusTask: focusTask,
    streak: streak,
    momentumScore: momentumScore,
    overdueTasks: overdueTasks,
    suggestions: suggestions,
  );
});