import 'package:momentum_app/data/models/habit.dart';

class MockHabitRepository {
  List<Habit> getTodayHabits() {
    return const [
      Habit(
        id: '1',
        title: 'Read 10 pages',
        streak: 7,
        completedToday: false,
      ),
      Habit(
        id: '2',
        title: 'Drink 2L water',
        streak: 12,
        completedToday: true,
      ),
    ];
  }
}