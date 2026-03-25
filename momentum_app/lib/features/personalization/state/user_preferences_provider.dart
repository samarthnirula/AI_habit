import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/storage/shared_pref_provider.dart';
import 'package:momentum_app/data/models/user_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

final userPreferencesProvider =
    StateNotifierProvider<UserPreferencesNotifier, UserPreferences>((ref) {
  final prefs = ref.read(sharedPrefsProvider);
  return UserPreferencesNotifier(prefs);
});

class UserPreferencesNotifier extends StateNotifier<UserPreferences> {
  UserPreferencesNotifier(this._prefs) : super(_load(_prefs));

  final SharedPreferences _prefs;
  static const _storageKey = 'user_preferences_v2';

  static UserPreferences _load(SharedPreferences prefs) {
    final raw = prefs.getString(_storageKey);

    if (raw == null || raw.isEmpty) {
      return UserPreferences.defaults();
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return UserPreferences.fromMap(decoded);
    } catch (_) {
      return UserPreferences.defaults();
    }
  }

  Future<void> _save() async {
    await _prefs.setString(_storageKey, jsonEncode(state.toMap()));
  }

  Future<void> updateAll(UserPreferences preferences) async {
    state = preferences;
    await _save();
  }

  Future<void> updatePrimaryFocus(String value) async {
    state = state.copyWith(primaryFocus: value);
    await _save();
  }

  Future<void> updatePreferredHoursPerDay(int value) async {
    state = state.copyWith(preferredHoursPerDay: value);
    await _save();
  }

  Future<void> updateHeavyTasksFirst(bool value) async {
    state = state.copyWith(heavyTasksFirst: value);
    await _save();
  }

  Future<void> updateLighterWeekends(bool value) async {
    state = state.copyWith(lighterWeekends: value);
    await _save();
  }

  Future<void> updateSleepTime({
    required int hour,
    required int minute,
  }) async {
    state = state.copyWith(
      idealSleepHour: hour,
      idealSleepMinute: minute,
    );
    await _save();
  }

  Future<void> updateWakeTime({
    required int hour,
    required int minute,
  }) async {
    state = state.copyWith(
      idealWakeHour: hour,
      idealWakeMinute: minute,
    );
    await _save();
  }

  Future<void> updateSleepProtectionBufferMinutes(int value) async {
    state = state.copyWith(
      sleepProtectionBufferMinutes: value,
    );
    await _save();
  }

  Future<void> updateTaskTransitionMinutes(int value) async {
    state = state.copyWith(
      taskTransitionMinutes: value,
    );
    await _save();
  }
}