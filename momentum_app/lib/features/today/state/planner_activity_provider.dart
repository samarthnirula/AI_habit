import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/storage/shared_pref_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

final plannerActivityProvider =
    StateNotifierProvider<PlannerActivityNotifier, List<String>>((ref) {
  final prefs = ref.read(sharedPrefsProvider);
  return PlannerActivityNotifier(prefs);
});

class PlannerActivityNotifier extends StateNotifier<List<String>> {
  PlannerActivityNotifier(this._prefs) : super(_load(_prefs));

  final SharedPreferences _prefs;
  static const _storageKey = 'planner_activity_days_v1';

  static List<String> _load(SharedPreferences prefs) {
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => e.toString()).toList()..sort();
    } catch (_) {
      return [];
    }
  }

  Future<void> _save() async {
    await _prefs.setString(_storageKey, jsonEncode(state));
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  Future<void> recordTodayActivity() async {
    final today = _todayKey();
    if (state.contains(today)) return;

    state = [...state, today]..sort();
    await _save();
  }

  int currentStreak() {
    if (state.isEmpty) return 0;

    final dates = state.map(_parseLooseDate).whereType<DateTime>().toList()
      ..sort();

    if (dates.isEmpty) return 0;

    final normalizedToday = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );

    final dateSet = {
      for (final d in dates) DateTime(d.year, d.month, d.day),
    };

    var streak = 0;
    var cursor = normalizedToday;

    while (dateSet.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    return streak;
  }

  DateTime? _parseLooseDate(String raw) {
    final parts = raw.split('-');
    if (parts.length != 3) return null;

    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);

    if (year == null || month == null || day == null) return null;

    try {
      return DateTime(year, month, day);
    } catch (_) {
      return null;
    }
  }
}