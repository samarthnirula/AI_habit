import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/utils/local_storage.dart';
import 'package:momentum_app/data/models/habit.dart';
import 'package:momentum_app/data/repositories/mock_habit_repository.dart';

class TodayHabitsNotifier extends StateNotifier<List<Habit>> {
  final MockHabitRepository _repository;
  final LocalStorage _localStorage;

  TodayHabitsNotifier(this._repository, this._localStorage)
      : super(_repository.getTodayHabits()) {
    loadHabits();
  }

  Future<void> loadHabits() async {
    final savedHabits = await _localStorage.loadHabits();
    if (savedHabits != null) {
      state = savedHabits;
    }
  }

  Future<void> toggleHabit(String habitId) async {
    state = state.map((habit) {
      if (habit.id == habitId) {
        final completedToday = !habit.completedToday;
        return Habit(
          id: habit.id,
          title: habit.title,
          streak: completedToday ? habit.streak + 1 : habit.streak - 1,
          completedToday: completedToday,
        );
      }
      return habit;
    }).toList();

    await _localStorage.saveHabits(state);
  }
}