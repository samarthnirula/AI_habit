import 'dart:convert';
import 'package:momentum_app/data/models/habit.dart';
import 'package:momentum_app/data/models/planner_settings.dart';
import 'package:momentum_app/data/models/task.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorage {
  static const _tasksKey = 'today_tasks';
  static const _habitsKey = 'today_habits';
  static const _plannerSettingsKey = 'planner_settings';

  Future<void> saveTasks(List<Task> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = tasks.map((task) => jsonEncode(task.toMap())).toList();
    await prefs.setStringList(_tasksKey, encoded);
  }

  Future<List<Task>?> loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_tasksKey);
    if (stored == null) return null;
    return stored
        .map((item) => Task.fromMap(jsonDecode(item) as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveHabits(List<Habit> habits) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = habits.map((habit) => jsonEncode(habit.toMap())).toList();
    await prefs.setStringList(_habitsKey, encoded);
  }

  Future<List<Habit>?> loadHabits() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getStringList(_habitsKey);
    if (stored == null) return null;
    return stored
        .map((item) => Habit.fromMap(jsonDecode(item) as Map<String, dynamic>))
        .toList();
  }

  Future<void> savePlannerSettings(PlannerSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _plannerSettingsKey,
      jsonEncode(settings.toMap()),
    );
  }

  Future<PlannerSettings?> loadPlannerSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_plannerSettingsKey);
    if (stored == null) return null;
    return PlannerSettings.fromMap(
      jsonDecode(stored) as Map<String, dynamic>,
    );
  }
}