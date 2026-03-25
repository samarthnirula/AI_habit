class Habit {
  final String id;
  final String title;
  final int streak;
  final bool completedToday;

  const Habit({
    required this.id,
    required this.title,
    required this.streak,
    required this.completedToday,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'streak': streak,
      'completedToday': completedToday,
    };
  }

  factory Habit.fromMap(Map<String, dynamic> map) {
    return Habit(
      id: map['id'] as String,
      title: map['title'] as String,
      streak: map['streak'] as int,
      completedToday: map['completedToday'] as bool,
    );
  }
}