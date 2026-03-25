class ReminderPreferences {
  final bool dailyReminderEnabled;
  final int dailyReminderHour;
  final int dailyReminderMinute;
  final bool habitRemindersEnabled;
  final bool overdueRemindersEnabled;

  const ReminderPreferences({
    required this.dailyReminderEnabled,
    required this.dailyReminderHour,
    required this.dailyReminderMinute,
    required this.habitRemindersEnabled,
    required this.overdueRemindersEnabled,
  });

  factory ReminderPreferences.defaults() {
    return const ReminderPreferences(
      dailyReminderEnabled: true,
      dailyReminderHour: 9,
      dailyReminderMinute: 0,
      habitRemindersEnabled: true,
      overdueRemindersEnabled: false,
    );
  }

  ReminderPreferences copyWith({
    bool? dailyReminderEnabled,
    int? dailyReminderHour,
    int? dailyReminderMinute,
    bool? habitRemindersEnabled,
    bool? overdueRemindersEnabled,
  }) {
    return ReminderPreferences(
      dailyReminderEnabled:
          dailyReminderEnabled ?? this.dailyReminderEnabled,
      dailyReminderHour: dailyReminderHour ?? this.dailyReminderHour,
      dailyReminderMinute: dailyReminderMinute ?? this.dailyReminderMinute,
      habitRemindersEnabled:
          habitRemindersEnabled ?? this.habitRemindersEnabled,
      overdueRemindersEnabled:
          overdueRemindersEnabled ?? this.overdueRemindersEnabled,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'dailyReminderEnabled': dailyReminderEnabled,
      'dailyReminderHour': dailyReminderHour,
      'dailyReminderMinute': dailyReminderMinute,
      'habitRemindersEnabled': habitRemindersEnabled,
      'overdueRemindersEnabled': overdueRemindersEnabled,
    };
  }

  factory ReminderPreferences.fromMap(Map<String, dynamic> map) {
    return ReminderPreferences(
      dailyReminderEnabled:
          map['dailyReminderEnabled'] as bool? ?? true,
      dailyReminderHour: map['dailyReminderHour'] as int? ?? 9,
      dailyReminderMinute: map['dailyReminderMinute'] as int? ?? 0,
      habitRemindersEnabled:
          map['habitRemindersEnabled'] as bool? ?? true,
      overdueRemindersEnabled:
          map['overdueRemindersEnabled'] as bool? ?? false,
    );
  }
}