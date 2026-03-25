import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/storage/shared_pref_provider.dart';
import 'package:momentum_app/features/today/state/planner_activity_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

final todayHabitsProvider =
    StateNotifierProvider<TodayHabitsNotifier, List<TodayHabit>>((ref) {
  final prefs = ref.read(sharedPrefsProvider);
  return TodayHabitsNotifier(ref, prefs);
});

class TodayHabitsNotifier extends StateNotifier<List<TodayHabit>> {
  TodayHabitsNotifier(this.ref, this._prefs) : super(_loadInitialHabits(_prefs));

  final Ref ref;
  final SharedPreferences _prefs;
  static const _storageKey = 'today_habits_v3';

  static List<TodayHabit> _loadInitialHabits(SharedPreferences prefs) {
    final raw = prefs.getString(_storageKey);
    final todayKey = _todayKey();

    if (raw == null || raw.isEmpty) {
      final defaults = [
        TodayHabit(
          id: _id(),
          title: 'Drink water',
          streak: 4,
          completedToday: false,
          lastCompletedDate: null,
        ),
        TodayHabit(
          id: _id(),
          title: 'Read 10 pages',
          streak: 7,
          completedToday: false,
          lastCompletedDate: null,
        ),
        TodayHabit(
          id: _id(),
          title: 'Workout',
          streak: 3,
          completedToday: false,
          lastCompletedDate: null,
        ),
      ];

      prefs.setString(
        _storageKey,
        jsonEncode(defaults.map((e) => e.toMap()).toList()),
      );

      return defaults;
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final loaded = decoded
          .map((item) => TodayHabit.fromMap(Map<String, dynamic>.from(item)))
          .toList();

      return loaded.map((habit) {
        return habit.copyWith(
          completedToday: habit.lastCompletedDate == todayKey,
        );
      }).toList();
    } catch (_) {
      return [
        TodayHabit(
          id: _id(),
          title: 'Drink water',
          streak: 4,
          completedToday: false,
          lastCompletedDate: null,
        ),
        TodayHabit(
          id: _id(),
          title: 'Read 10 pages',
          streak: 7,
          completedToday: false,
          lastCompletedDate: null,
        ),
        TodayHabit(
          id: _id(),
          title: 'Workout',
          streak: 3,
          completedToday: false,
          lastCompletedDate: null,
        ),
      ];
    }
  }

  Future<void> _saveHabits() async {
    final raw = jsonEncode(
      state.map((habit) => habit.toMap()).toList(),
    );
    await _prefs.setString(_storageKey, raw);
  }

  Future<bool> toggleHabit(String habitId) async {
    final todayKey = _todayKey();
    bool completedSomething = false;
    bool isNowCompleted = false;

    state = state.map((habit) {
      if (habit.id != habitId) return habit;

      if (!habit.completedToday) {
        completedSomething = true;
        isNowCompleted = true;
        return habit.copyWith(
          completedToday: true,
          streak: habit.lastCompletedDate == todayKey
              ? habit.streak
              : habit.streak + 1,
          lastCompletedDate: todayKey,
        );
      }

      return habit.copyWith(
        completedToday: false,
        streak: max(0, habit.streak - 1),
        lastCompletedDate: null,
      );
    }).toList();

    await _saveHabits();

    if (completedSomething) {
      await ref.read(plannerActivityProvider.notifier).recordTodayActivity();
    }

    return isNowCompleted;
  }

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  static String _id() {
    return '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}';
  }
}

class TodayHabit {
  final String id;
  final String title;
  final int streak;
  final bool completedToday;
  final String? lastCompletedDate;

  const TodayHabit({
    required this.id,
    required this.title,
    required this.streak,
    required this.completedToday,
    required this.lastCompletedDate,
  });

  TodayHabit copyWith({
    String? id,
    String? title,
    int? streak,
    bool? completedToday,
    String? lastCompletedDate,
  }) {
    return TodayHabit(
      id: id ?? this.id,
      title: title ?? this.title,
      streak: streak ?? this.streak,
      completedToday: completedToday ?? this.completedToday,
      lastCompletedDate: lastCompletedDate,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'streak': streak,
      'completedToday': completedToday,
      'lastCompletedDate': lastCompletedDate,
    };
  }

  factory TodayHabit.fromMap(Map<String, dynamic> map) {
    return TodayHabit(
      id: map['id'] as String,
      title: map['title'] as String,
      streak: map['streak'] as int? ?? 0,
      completedToday: map['completedToday'] as bool? ?? false,
      lastCompletedDate: map['lastCompletedDate'] as String?,
    );
  }
}