import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/storage/shared_pref_provider.dart';
import 'package:momentum_app/data/models/reminder_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

final reminderPreferencesProvider = StateNotifierProvider<
    ReminderPreferencesNotifier, ReminderPreferences>((ref) {
  final prefs = ref.read(sharedPrefsProvider);
  return ReminderPreferencesNotifier(prefs);
});

class ReminderPreferencesNotifier
    extends StateNotifier<ReminderPreferences> {
  ReminderPreferencesNotifier(this._prefs)
      : super(ReminderPreferences.defaults()) {
    _hydrate();
  }

  final SharedPreferences _prefs;
  static const _storageKey = 'reminder_preferences_v1';

  Future<void> _hydrate() async {
    await _prefs.reload();
    final raw = _prefs.getString(_storageKey);

    if (raw == null || raw.isEmpty) {
      state = ReminderPreferences.defaults();
      await _save();
      return;
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      state = ReminderPreferences.fromMap(decoded);
    } catch (_) {
      state = ReminderPreferences.defaults();
      await _save();
    }
  }

  Future<void> _save() async {
    await _prefs.setString(_storageKey, jsonEncode(state.toMap()));
    await _prefs.reload();
  }

  Future<void> updateDailyReminderEnabled(bool value) async {
    state = state.copyWith(dailyReminderEnabled: value);
    await _save();
  }

  Future<void> updateDailyReminderTime({
    required int hour,
    required int minute,
  }) async {
    state = state.copyWith(
      dailyReminderHour: hour,
      dailyReminderMinute: minute,
    );
    await _save();
  }

  Future<void> updateHabitRemindersEnabled(bool value) async {
    state = state.copyWith(habitRemindersEnabled: value);
    await _save();
  }

  Future<void> updateOverdueRemindersEnabled(bool value) async {
    state = state.copyWith(overdueRemindersEnabled: value);
    await _save();
  }

  Future<void> resetToDefaults() async {
    state = ReminderPreferences.defaults();
    await _save();
  }
}