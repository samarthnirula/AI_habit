import 'package:momentum_app/core/utils/app_date_utils.dart';
import 'package:momentum_app/data/models/task.dart';

enum TaskCommandType {
  none,
  delete,
  move,
}

class TaskCommandMatch {
  final TaskCommandType type;
  final Task? matchedTask;
  final DateTime? newDate;
  final int? newHour;
  final int? newMinute;
  final String? message;

  const TaskCommandMatch({
    required this.type,
    required this.matchedTask,
    required this.newDate,
    required this.newHour,
    required this.newMinute,
    required this.message,
  });

  factory TaskCommandMatch.none() {
    return const TaskCommandMatch(
      type: TaskCommandType.none,
      matchedTask: null,
      newDate: null,
      newHour: null,
      newMinute: null,
      message: null,
    );
  }
}

class TaskCommandService {
  TaskCommandMatch parseCommand({
    required String input,
    required List<Task> tasks,
  }) {
    final normalized = input.toLowerCase().trim();

    if (_isDeleteIntent(normalized)) {
      final task = _findTargetTask(normalized, tasks);
      if (task == null) {
        return const TaskCommandMatch(
          type: TaskCommandType.delete,
          matchedTask: null,
          newDate: null,
          newHour: null,
          newMinute: null,
          message: 'I could not figure out which task to delete.',
        );
      }

      return TaskCommandMatch(
        type: TaskCommandType.delete,
        matchedTask: task,
        newDate: null,
        newHour: null,
        newMinute: null,
        message: 'Deleted "${task.title}".',
      );
    }

    if (_isMoveIntent(normalized)) {
      final task = _findTargetTask(normalized, tasks);
      if (task == null) {
        return const TaskCommandMatch(
          type: TaskCommandType.move,
          matchedTask: null,
          newDate: null,
          newHour: null,
          newMinute: null,
          message: 'I could not figure out which task to move.',
        );
      }

      final parsedDate = _extractDate(normalized, fallback: task.date);
      final parsedTime = _extractTime(normalized);

      if (parsedDate == null && parsedTime == null) {
        return const TaskCommandMatch(
          type: TaskCommandType.move,
          matchedTask: null,
          newDate: null,
          newHour: null,
          newMinute: null,
          message: 'I understood that you want to move a task, but I could not find the new day or time.',
        );
      }

      return TaskCommandMatch(
        type: TaskCommandType.move,
        matchedTask: task,
        newDate: parsedDate ?? task.date,
        newHour: parsedTime?.$1,
        newMinute: parsedTime?.$2,
        message: 'Updated "${task.title}".',
      );
    }

    return TaskCommandMatch.none();
  }

  bool _isDeleteIntent(String input) {
    return [
      'delete',
      'remove',
      'cancel',
      'drop',
      'get rid of',
      'take off',
      'erase',
    ].any(input.contains);
  }

  bool _isMoveIntent(String input) {
    return [
      'move',
      'reschedule',
      'shift',
      'push',
      'change',
      'switch',
      'put',
    ].any(input.contains);
  }

  Task? _findTargetTask(String input, List<Task> tasks) {
    if (tasks.isEmpty) return null;

    final cleaned = _stripCommandWords(input);

    Task? bestTask;
    int bestScore = -1;

    for (final task in tasks) {
      final title = task.title.toLowerCase();
      int score = 0;

      for (final word in cleaned.split(RegExp(r'\s+'))) {
        if (word.isEmpty || word.length < 2) continue;
        if (title.contains(word)) {
          score += word.length;
        }
      }

      if (cleaned.contains(title)) {
        score += 100;
      }

      if (score > bestScore) {
        bestScore = score;
        bestTask = task;
      }
    }

    if (bestScore <= 0) {
      return null;
    }

    return bestTask;
  }

  String _stripCommandWords(String input) {
    var text = input.toLowerCase();

    text = text.replaceAll(
      RegExp(
        r'\b(delete|remove|cancel|drop|get rid of|take off|erase|move|reschedule|shift|push|change|switch|put|to|on|at|for|please|my|the)\b',
      ),
      ' ',
    );

    text = text.replaceAll(
      RegExp(
        r'\b(monday|tuesday|wednesday|thursday|friday|saturday|sunday|today|tomorrow|next week|next monday|next tuesday|next wednesday|next thursday|next friday|next saturday|next sunday)\b',
      ),
      ' ',
    );

    text = text.replaceAll(
      RegExp(r'\b\d{1,2}(?::\d{2})?\s*(am|pm)?\b'),
      ' ',
    );

    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text;
  }

  DateTime? _extractDate(String input, {DateTime? fallback}) {
    final today = AppDateUtils.dateOnly(DateTime.now());

    if (input.contains('today')) {
      return today;
    }

    if (input.contains('tomorrow')) {
      return today.add(const Duration(days: 1));
    }

    final nextWeekdayMatch = RegExp(
      r'next\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)',
    ).firstMatch(input);

    if (nextWeekdayMatch != null) {
      final weekday = _weekdayFromName(nextWeekdayMatch.group(1)!);
      if (weekday != null) {
        return _nextWeekdayAfterThisWeek(weekday, today);
      }
    }

    final weekdayMatch = RegExp(
      r'\b(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
    ).firstMatch(input);

    if (weekdayMatch != null) {
      final weekday = _weekdayFromName(weekdayMatch.group(1)!);
      if (weekday != null) {
        return AppDateUtils.nextWeekday(weekday);
      }
    }

    return fallback;
  }

  (int, int)? _extractTime(String input) {
    final match = RegExp(
      r'(\d{1,2})(?::(\d{2}))?\s*(am|pm)?',
    ).firstMatch(input);

    if (match == null) return null;

    var hour = int.parse(match.group(1)!);
    final minute = int.tryParse(match.group(2) ?? '') ?? 0;
    final period = match.group(3);

    if (period == 'am') {
      hour = hour == 12 ? 0 : hour;
    } else if (period == 'pm') {
      hour = hour == 12 ? 12 : hour + 12;
    } else {
      if (hour >= 1 && hour <= 8) {
        hour += 12;
      }
    }

    return (hour, minute);
  }

  int? _weekdayFromName(String value) {
    switch (value.toLowerCase()) {
      case 'monday':
        return 1;
      case 'tuesday':
        return 2;
      case 'wednesday':
        return 3;
      case 'thursday':
        return 4;
      case 'friday':
        return 5;
      case 'saturday':
        return 6;
      case 'sunday':
        return 7;
      default:
        return null;
    }
  }

  DateTime _nextWeekdayAfterThisWeek(int weekday, DateTime today) {
    final normalizedToday = AppDateUtils.dateOnly(today);
    final thisWeekStart =
        normalizedToday.subtract(Duration(days: normalizedToday.weekday - 1));
    final nextWeekStart = thisWeekStart.add(const Duration(days: 7));
    return nextWeekStart.add(Duration(days: weekday - 1));
  }
}