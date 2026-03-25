import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/storage/shared_pref_provider.dart';
import 'package:momentum_app/data/models/planner_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

final plannerSettingsProvider =
    StateNotifierProvider<PlannerSettingsNotifier, PlannerSettings>((ref) {
  final prefs = ref.read(sharedPrefsProvider);
  return PlannerSettingsNotifier(prefs);
});

class PlannerSettingsNotifier extends StateNotifier<PlannerSettings> {
  PlannerSettingsNotifier(this._prefs) : super(PlannerSettings.defaults()) {
    _hydrate();
  }

  final SharedPreferences _prefs;
  static const _storageKey = 'planner_settings_v2';

  Future<void> _hydrate() async {
    await _prefs.reload();
    final raw = _prefs.getString(_storageKey);

    if (raw == null || raw.isEmpty) {
      state = PlannerSettings.defaults();
      await _save();
      return;
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      state = PlannerSettings.fromMap(decoded);
    } catch (_) {
      state = PlannerSettings.defaults();
      await _save();
    }
  }

  Future<void> _save() async {
    await _prefs.setString(_storageKey, jsonEncode(state.toMap()));
    await _prefs.reload();
  }

  Future<void> updateDailyMinutesCap(int value) async {
    state = state.copyWith(dailyMinutesCap: value);
    await _save();
  }

  Future<void> updateMaxHeavyTasksPerDay(int value) async {
    state = state.copyWith(maxHeavyTasksPerDay: value);
    await _save();
  }

  Future<void> updateAll(PlannerSettings next) async {
    state = next;
    await _save();
  }

  Future<void> resetToDefaults() async {
    state = PlannerSettings.defaults();
    await _save();
  }
}