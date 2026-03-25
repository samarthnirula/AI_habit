class AiPlannerTask {
  final String title;
  final int durationMinutes;
  final String? date;
  final String? startTime;
  final String? endTime;
  final bool isHeavy;
  final int priority;

  const AiPlannerTask({
    required this.title,
    required this.durationMinutes,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.isHeavy,
    required this.priority,
  });

  factory AiPlannerTask.fromMap(Map<String, dynamic> map) {
    return AiPlannerTask(
      title: (map['title'] as String? ?? '').trim(),
      durationMinutes: (map['durationMinutes'] as num?)?.round() ?? 30,
      date: map['date'] as String?,
      startTime: map['startTime'] as String?,
      endTime: map['endTime'] as String?,
      isHeavy: map['isHeavy'] as bool? ?? false,
      priority: (map['priority'] as num?)?.round() ?? 2,
    );
  }
}