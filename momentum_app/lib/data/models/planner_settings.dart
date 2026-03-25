class PlannerSettings {
  final int dailyMinutesCap;
  final int maxHeavyTasksPerDay;

  const PlannerSettings({
    required this.dailyMinutesCap,
    required this.maxHeavyTasksPerDay,
  });

  factory PlannerSettings.defaults() {
    return const PlannerSettings(
      dailyMinutesCap: 300,
      maxHeavyTasksPerDay: 3,
    );
  }

  PlannerSettings copyWith({
    int? dailyMinutesCap,
    int? maxHeavyTasksPerDay,
  }) {
    return PlannerSettings(
      dailyMinutesCap: dailyMinutesCap ?? this.dailyMinutesCap,
      maxHeavyTasksPerDay:
          maxHeavyTasksPerDay ?? this.maxHeavyTasksPerDay,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'dailyMinutesCap': dailyMinutesCap,
      'maxHeavyTasksPerDay': maxHeavyTasksPerDay,
    };
  }

  factory PlannerSettings.fromMap(Map<String, dynamic> map) {
    return PlannerSettings(
      dailyMinutesCap: map['dailyMinutesCap'] as int? ?? 300,
      maxHeavyTasksPerDay: map['maxHeavyTasksPerDay'] as int? ?? 3,
    );
  }
}