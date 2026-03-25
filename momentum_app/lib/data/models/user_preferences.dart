class UserPreferences {
  final String primaryFocus;
  final int preferredHoursPerDay;
  final bool heavyTasksFirst;
  final bool lighterWeekends;

  final int idealSleepHour;
  final int idealSleepMinute;
  final int idealWakeHour;
  final int idealWakeMinute;

  final int sleepProtectionBufferMinutes;
  final int taskTransitionMinutes;

  const UserPreferences({
    required this.primaryFocus,
    required this.preferredHoursPerDay,
    required this.heavyTasksFirst,
    required this.lighterWeekends,
    required this.idealSleepHour,
    required this.idealSleepMinute,
    required this.idealWakeHour,
    required this.idealWakeMinute,
    required this.sleepProtectionBufferMinutes,
    required this.taskTransitionMinutes,
  });

  factory UserPreferences.defaults() {
    return const UserPreferences(
      primaryFocus: 'balanced',
      preferredHoursPerDay: 3,
      heavyTasksFirst: true,
      lighterWeekends: true,
      idealSleepHour: 23,
      idealSleepMinute: 0,
      idealWakeHour: 7,
      idealWakeMinute: 0,
      sleepProtectionBufferMinutes: 60,
      taskTransitionMinutes: 15,
    );
  }

  UserPreferences copyWith({
    String? primaryFocus,
    int? preferredHoursPerDay,
    bool? heavyTasksFirst,
    bool? lighterWeekends,
    int? idealSleepHour,
    int? idealSleepMinute,
    int? idealWakeHour,
    int? idealWakeMinute,
    int? sleepProtectionBufferMinutes,
    int? taskTransitionMinutes,
  }) {
    return UserPreferences(
      primaryFocus: primaryFocus ?? this.primaryFocus,
      preferredHoursPerDay: preferredHoursPerDay ?? this.preferredHoursPerDay,
      heavyTasksFirst: heavyTasksFirst ?? this.heavyTasksFirst,
      lighterWeekends: lighterWeekends ?? this.lighterWeekends,
      idealSleepHour: idealSleepHour ?? this.idealSleepHour,
      idealSleepMinute: idealSleepMinute ?? this.idealSleepMinute,
      idealWakeHour: idealWakeHour ?? this.idealWakeHour,
      idealWakeMinute: idealWakeMinute ?? this.idealWakeMinute,
      sleepProtectionBufferMinutes:
          sleepProtectionBufferMinutes ?? this.sleepProtectionBufferMinutes,
      taskTransitionMinutes:
          taskTransitionMinutes ?? this.taskTransitionMinutes,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'primaryFocus': primaryFocus,
      'preferredHoursPerDay': preferredHoursPerDay,
      'heavyTasksFirst': heavyTasksFirst,
      'lighterWeekends': lighterWeekends,
      'idealSleepHour': idealSleepHour,
      'idealSleepMinute': idealSleepMinute,
      'idealWakeHour': idealWakeHour,
      'idealWakeMinute': idealWakeMinute,
      'sleepProtectionBufferMinutes': sleepProtectionBufferMinutes,
      'taskTransitionMinutes': taskTransitionMinutes,
    };
  }

  factory UserPreferences.fromMap(Map<String, dynamic> map) {
    final defaults = UserPreferences.defaults();

    return UserPreferences(
      primaryFocus: map['primaryFocus'] as String? ?? defaults.primaryFocus,
      preferredHoursPerDay:
          map['preferredHoursPerDay'] as int? ?? defaults.preferredHoursPerDay,
      heavyTasksFirst:
          map['heavyTasksFirst'] as bool? ?? defaults.heavyTasksFirst,
      lighterWeekends:
          map['lighterWeekends'] as bool? ?? defaults.lighterWeekends,
      idealSleepHour:
          map['idealSleepHour'] as int? ?? defaults.idealSleepHour,
      idealSleepMinute:
          map['idealSleepMinute'] as int? ?? defaults.idealSleepMinute,
      idealWakeHour: map['idealWakeHour'] as int? ?? defaults.idealWakeHour,
      idealWakeMinute:
          map['idealWakeMinute'] as int? ?? defaults.idealWakeMinute,
      sleepProtectionBufferMinutes:
          map['sleepProtectionBufferMinutes'] as int? ??
              defaults.sleepProtectionBufferMinutes,
      taskTransitionMinutes:
          map['taskTransitionMinutes'] as int? ??
              defaults.taskTransitionMinutes,
    );
  }
}