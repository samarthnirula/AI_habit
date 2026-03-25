import 'package:momentum_app/data/models/task.dart';
import 'package:momentum_app/features/plan/state/plan_generator.dart';

class HybridPlannerService {
  final PlanGenerator _parser = PlanGenerator();

  List<Task> parseTasks(String message) {
    final tasks = _parser.generateFromBrainDump(message);
    return tasks;
  }

  bool shouldUseParser(String message) {
    final lower = message.toLowerCase();

    const planningKeywords = [
      'schedule',
      'plan',
      'every',
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
      'daily',
      'weekly',
      'workout',
      'study',
      'work',
      'gym',
      'class',
      'exam',
      'assignment',
      'meeting',
      'practice',
      'review',
      'before',
      'by',
      'until',
    ];

    final hasWeeklyPlannerIntent = isWeeklyPlanningRequest(message);
    if (hasWeeklyPlannerIntent) {
      return false;
    }

    return planningKeywords.any((k) => lower.contains(k));
  }

  bool isWeeklyPlanningRequest(String message) {
    final lower = message.toLowerCase();

    const weeklyPhrases = [
      'plan my week',
      'organize my week',
      'organise my week',
      'build my week',
      'make my week',
      'weekly plan',
      'schedule my week',
      'help me plan my week',
      'help me organize my week',
      'help me organise my week',
      'structure my week',
      'set up my week',
      'map out my week',
      'make this week less overwhelming',
      'balance my week',
    ];

    return weeklyPhrases.any(lower.contains);
  }
}