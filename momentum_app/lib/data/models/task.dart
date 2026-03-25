import 'package:momentum_app/core/utils/app_date_utils.dart';

class Task {
  final String id;
  final String title;
  final bool completed;
  final int duration;
  final DateTime? date;
  final DateTime? startTime;
  final DateTime? endTime;
  final bool isHeavy;
  final String source;
  final int priority;

  const Task({
    required this.id,
    required this.title,
    required this.completed,
    required this.duration,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.isHeavy,
    required this.source,
    required this.priority,
  });

  Task copyWith({
    String? id,
    String? title,
    bool? completed,
    int? duration,
    DateTime? date,
    bool clearDate = false,
    DateTime? startTime,
    bool clearStartTime = false,
    DateTime? endTime,
    bool clearEndTime = false,
    bool? isHeavy,
    String? source,
    int? priority,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      completed: completed ?? this.completed,
      duration: duration ?? this.duration,
      date: clearDate ? null : (date ?? this.date),
      startTime: clearStartTime ? null : (startTime ?? this.startTime),
      endTime: clearEndTime ? null : (endTime ?? this.endTime),
      isHeavy: isHeavy ?? this.isHeavy,
      source: source ?? this.source,
      priority: priority ?? this.priority,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'completed': completed,
      'duration': duration,
      'date': date?.toIso8601String(),
      'startTime': startTime?.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'isHeavy': isHeavy,
      'source': source,
      'priority': priority,
    };
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    DateTime? parsedDate;
    DateTime? parsedStartTime;
    DateTime? parsedEndTime;

    final rawDate = map['date'];
    if (rawDate is String && rawDate.isNotEmpty) {
      parsedDate = AppDateUtils.dateOnly(DateTime.parse(rawDate));
    } else {
      final legacyDay = map['day'];
      if (legacyDay is int) {
        if (legacyDay == 0) {
          parsedDate = null;
        } else if (legacyDay >= 1 && legacyDay <= 7) {
          parsedDate = AppDateUtils.nextWeekday(legacyDay);
        }
      }
    }

    final rawStartTime = map['startTime'];
    if (rawStartTime is String && rawStartTime.isNotEmpty) {
      parsedStartTime = DateTime.parse(rawStartTime);
    }

    final rawEndTime = map['endTime'];
    if (rawEndTime is String && rawEndTime.isNotEmpty) {
      parsedEndTime = DateTime.parse(rawEndTime);
    }

    return Task(
      id: (map['id'] as String?) ?? '',
      title: (map['title'] as String?) ?? '',
      completed: (map['completed'] as bool?) ?? false,
      duration: (map['duration'] as int?) ?? 30,
      date: parsedDate,
      startTime: parsedStartTime,
      endTime: parsedEndTime,
      isHeavy: (map['isHeavy'] as bool?) ?? false,
      source: (map['source'] as String?) ?? 'manual',
      priority: (map['priority'] as int?) ?? 2,
    );
  }
}