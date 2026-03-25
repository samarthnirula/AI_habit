import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/storage/shared_pref_provider.dart';
import 'package:momentum_app/core/utils/app_date_utils.dart';
import 'package:momentum_app/data/models/task.dart';
import 'package:momentum_app/features/personalization/state/user_preferences_provider.dart';
import 'package:momentum_app/features/settings/state/settings_providers.dart';

final todayTasksProvider =
    StateNotifierProvider<TodayTasksNotifier, List<Task>>((ref) {
  final prefs = ref.read(sharedPrefsProvider);
  return TodayTasksNotifier(ref, prefs);
});

class SmartAddResult {
  final int added;
  final int skipped;

  const SmartAddResult({
    required this.added,
    required this.skipped,
  });
}

class TodayTasksNotifier extends StateNotifier<List<Task>> {
  TodayTasksNotifier(this._ref, this._prefs) : super([]) {
    _hydrate();
  }

  final Ref _ref;
  final dynamic _prefs;

  static const _storageKey = 'today_tasks_v3';

  Future<void> _hydrate() async {
    await _prefs.reload();
    final raw = _prefs.getString(_storageKey);

    if (raw == null || raw.isEmpty) {
      state = [];
      return;
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      state = decoded
          .map((item) => Task.fromMap(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      state = [];
      await _save();
    }
  }

  Future<void> _save() async {
    final encoded = jsonEncode(
      state.map((task) => task.toMap()).toList(),
    );
    await _prefs.setString(_storageKey, encoded);
    await _prefs.reload();
  }

  String _newId() {
    return '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}';
  }

  Future<void> addTask({
    required String title,
    required int duration,
    DateTime? date,
    DateTime? startTime,
    DateTime? endTime,
    bool? isHeavy,
    int? priority,
    String source = 'manual',
  }) async {
    final heavy = isHeavy ?? _isHeavyTask(title, duration);
    final resolvedPriority = priority ?? _estimatePriority(title, heavy);

    final task = Task(
      id: _newId(),
      title: title.trim(),
      completed: false,
      duration: duration,
      date: date == null ? null : AppDateUtils.dateOnly(date),
      startTime: startTime,
      endTime: endTime,
      isHeavy: heavy,
      source: source,
      priority: resolvedPriority,
    );

    state = [...state, task];
    await _save();
  }

  Future<void> addTasks(List<Task> tasks) async {
    state = [...state, ...tasks];
    await _save();
  }

  Future<SmartAddResult> addTasksSmartly(List<Task> tasks) async {
    if (tasks.isEmpty) {
      return const SmartAddResult(added: 0, skipped: 0);
    }

    final sorted = [...tasks]..sort((a, b) {
        if (a.priority != b.priority) {
          return a.priority.compareTo(b.priority);
        }
        if (a.isHeavy != b.isHeavy) {
          return a.isHeavy ? -1 : 1;
        }
        return b.duration.compareTo(a.duration);
      });

    final working = [...state];
    int added = 0;
    int skipped = 0;

    for (final original in sorted) {
      final placed = _placeTaskSmartly(
        task: original.copyWith(
          id: original.id.isEmpty ? _newId() : original.id,
        ),
        tasks: working,
      );

      if (placed != null) {
        working.add(placed);
        added++;
      } else {
        skipped++;
      }
    }

    state = working;
    await _save();

    return SmartAddResult(
      added: added,
      skipped: skipped,
    );
  }

  Future<void> replaceAll(List<Task> tasks) async {
    state = [...tasks];
    await _save();
  }

  Future<void> editTask({
    required String taskId,
    required String title,
    required int duration,
    DateTime? date,
    DateTime? startTime,
    DateTime? endTime,
    bool? isHeavy,
    int? priority,
  }) async {
    state = [
      for (final task in state)
        if (task.id == taskId)
          task.copyWith(
            title: title.trim(),
            duration: duration,
            date: date == null ? null : AppDateUtils.dateOnly(date),
            startTime: startTime,
            endTime: endTime,
            isHeavy: isHeavy ?? _isHeavyTask(title, duration),
            priority: priority ??
                _estimatePriority(
                  title,
                  isHeavy ?? _isHeavyTask(title, duration),
                ),
          )
        else
          task,
    ];

    await _save();
  }

  Future<void> deleteTask(String taskId) async {
    state = state.where((task) => task.id != taskId).toList();
    await _save();
  }

  Future<bool> toggleTask(String taskId) async {
    bool completedNow = false;

    state = [
      for (final task in state)
        if (task.id == taskId)
          (() {
            final next = task.copyWith(completed: !task.completed);
            completedNow = next.completed;
            return next;
          })()
        else
          task,
    ];

    await _save();
    return completedNow;
  }

  bool wouldOverlapTimedTask({
    required DateTime date,
    required DateTime startTime,
    required DateTime endTime,
    String? excludingTaskId,
  }) {
    final targetDate = AppDateUtils.dateOnly(date);

    for (final task in state) {
      if (excludingTaskId != null && task.id == excludingTaskId) {
        continue;
      }

      if (task.date == null ||
          !AppDateUtils.isSameDate(task.date!, targetDate) ||
          task.startTime == null ||
          task.endTime == null) {
        continue;
      }

      final existingStart = task.startTime!;
      final existingEnd = task.endTime!;

      final overlaps =
          startTime.isBefore(existingEnd) && endTime.isAfter(existingStart);

      if (overlaps) {
        return true;
      }
    }

    return false;
  }

  bool wouldExceedDateLimit({
    required DateTime date,
    required int duration,
    required bool isHeavy,
    String? excludingTaskId,
  }) {
    final settings = _ref.read(plannerSettingsProvider);
    final targetDate = AppDateUtils.dateOnly(date);

    final dayTasks = state.where((task) {
      if (excludingTaskId != null && task.id == excludingTaskId) {
        return false;
      }
      if (task.date == null) return false;
      return AppDateUtils.isSameDate(task.date!, targetDate);
    }).toList();

    final totalMinutes =
        dayTasks.fold<int>(0, (sum, task) => sum + task.duration);
    if (totalMinutes + duration > settings.dailyMinutesCap) {
      return true;
    }

    final heavyCount = dayTasks.where((task) => task.isHeavy).length;
    if (isHeavy && heavyCount >= settings.maxHeavyTasksPerDay) {
      return true;
    }

    return false;
  }

  Future<int> deleteAllScheduledTasks() async {
    final before = state.length;
    state = [
      for (final task in state)
        if (task.date == null) task,
    ];
    await _save();
    return before - state.length;
  }

  Future<int> deleteAllTasks() async {
    final removed = state.length;
    state = [];
    await _save();
    return removed;
  }

  Future<int> deleteTasksForSingleDate(DateTime date) async {
    final target = AppDateUtils.dateOnly(date);
    final before = state.length;

    state = [
      for (final task in state)
        if (task.date == null || !AppDateUtils.isSameDate(task.date!, target))
          task,
    ];

    await _save();
    return before - state.length;
  }

  Future<int> deleteTasksInRange({
    required DateTime start,
    required DateTime end,
  }) async {
    final normalizedStart = AppDateUtils.dateOnly(start);
    final normalizedEnd = AppDateUtils.dateOnly(end);
    final before = state.length;

    state = [
      for (final task in state)
        if (task.date == null ||
            task.date!.isBefore(normalizedStart) ||
            task.date!.isAfter(normalizedEnd))
          task,
    ];

    await _save();
    return before - state.length;
  }

  Future<int> deleteInboxTasks() async {
    final before = state.length;
    state = [
      for (final task in state)
        if (task.date != null) task,
    ];
    await _save();
    return before - state.length;
  }

  Future<int> deleteCompletedTasks() async {
    final before = state.length;
    state = [
      for (final task in state)
        if (!task.completed) task,
    ];
    await _save();
    return before - state.length;
  }

  Future<int> scheduleInboxTasks() async {
    final inbox = state.where((task) => task.date == null).toList();
    if (inbox.isEmpty) return 0;

    final updated = [...state];
    int moved = 0;

    for (final task in inbox) {
      final scheduled = _scheduleTaskIntoNextAvailableSlot(
        task: task,
        tasks: updated,
      );

      if (scheduled != null) {
        final index = updated.indexWhere((t) => t.id == task.id);
        if (index != -1) {
          updated[index] = scheduled;
          moved++;
        }
      }
    }

    state = updated;
    await _save();
    return moved;
  }

  Future<void> applySuggestedReschedule({
    required String taskId,
    required DateTime targetDate,
  }) async {
    final task = state.where((t) => t.id == taskId).cast<Task?>().firstWhere(
          (t) => t != null,
          orElse: () => null,
        );

    if (task == null) return;

    final scheduled = _scheduleTaskIntoNextAvailableSlot(
      task: task.copyWith(
        date: AppDateUtils.dateOnly(targetDate),
        startTime: null,
        endTime: null,
      ),
      tasks: state.where((t) => t.id != taskId).toList(),
      preferredDate: AppDateUtils.dateOnly(targetDate),
    );

    if (scheduled == null) return;

    state = [
      for (final t in state)
        if (t.id == taskId) scheduled else t,
    ];

    await _save();
  }

  Task? _placeTaskSmartly({
    required Task task,
    required List<Task> tasks,
  }) {
    final normalizedTask = task.copyWith(
      date: task.date == null ? null : AppDateUtils.dateOnly(task.date!),
    );

    // If task has an explicit timed slot, try to keep it.
    if (normalizedTask.date != null &&
        normalizedTask.startTime != null &&
        normalizedTask.endTime != null) {
      final explicitDate = AppDateUtils.dateOnly(normalizedTask.date!);
      final explicitStart = DateTime(
        explicitDate.year,
        explicitDate.month,
        explicitDate.day,
        normalizedTask.startTime!.hour,
        normalizedTask.startTime!.minute,
      );
      final explicitEnd = DateTime(
        explicitDate.year,
        explicitDate.month,
        explicitDate.day,
        normalizedTask.endTime!.hour,
        normalizedTask.endTime!.minute,
      );

      if (_canPlaceExplicitSlot(
        date: explicitDate,
        start: explicitStart,
        end: explicitEnd,
        duration: normalizedTask.duration,
        isHeavy: normalizedTask.isHeavy,
        tasks: tasks,
      )) {
        return normalizedTask.copyWith(
          date: explicitDate,
          startTime: explicitStart,
          endTime: explicitEnd,
        );
      }

      // If exact slot fails, try same day smart placement.
      final reslottedSameDay = _scheduleTaskIntoNextAvailableSlot(
        task: normalizedTask.copyWith(
          date: explicitDate,
          startTime: null,
          endTime: null,
        ),
        tasks: tasks,
        preferredDate: explicitDate,
      );

      if (reslottedSameDay != null) {
        return reslottedSameDay;
      }

      // Last fallback: next best day.
      return _scheduleTaskIntoNextAvailableSlot(
        task: normalizedTask.copyWith(
          date: explicitDate,
          startTime: null,
          endTime: null,
        ),
        tasks: tasks,
      );
    }

    // If task has date but no time, place intelligently on that day or later.
    if (normalizedTask.date != null) {
      final preferredDate = AppDateUtils.dateOnly(normalizedTask.date!);
      final placed = _scheduleTaskIntoNextAvailableSlot(
        task: normalizedTask.copyWith(
          startTime: null,
          endTime: null,
        ),
        tasks: tasks,
        preferredDate: preferredDate,
      );

      if (placed != null) {
        return placed;
      }
    }

    // Inbox or unspecific day.
    return _scheduleTaskIntoNextAvailableSlot(
      task: normalizedTask.copyWith(
        date: normalizedTask.date,
        startTime: null,
        endTime: null,
      ),
      tasks: tasks,
    );
  }

  bool _canPlaceExplicitSlot({
    required DateTime date,
    required DateTime start,
    required DateTime end,
    required int duration,
    required bool isHeavy,
    required List<Task> tasks,
  }) {
    final preferences = _ref.read(userPreferencesProvider);

    if (!_isWithinWakeSleepBounds(
      start: start,
      end: end,
      preferences: preferences,
    )) {
      return false;
    }

    if (_wouldOverlapTimedTaskInList(
      tasks: tasks,
      date: date,
      startTime: start,
      endTime: end,
    )) {
      return false;
    }

    if (_wouldExceedDateLimitInList(
      tasks: tasks,
      date: date,
      duration: duration,
      isHeavy: isHeavy,
    )) {
      return false;
    }

    return true;
  }

  bool _wouldOverlapTimedTaskInList({
    required List<Task> tasks,
    required DateTime date,
    required DateTime startTime,
    required DateTime endTime,
  }) {
    final targetDate = AppDateUtils.dateOnly(date);

    for (final task in tasks) {
      if (task.date == null ||
          !AppDateUtils.isSameDate(task.date!, targetDate) ||
          task.startTime == null ||
          task.endTime == null) {
        continue;
      }

      final overlaps =
          startTime.isBefore(task.endTime!) && endTime.isAfter(task.startTime!);

      if (overlaps) return true;
    }

    return false;
  }

  bool _wouldExceedDateLimitInList({
    required List<Task> tasks,
    required DateTime date,
    required int duration,
    required bool isHeavy,
  }) {
    final settings = _ref.read(plannerSettingsProvider);
    final targetDate = AppDateUtils.dateOnly(date);

    final dayTasks = tasks.where((task) {
      if (task.date == null) return false;
      return AppDateUtils.isSameDate(task.date!, targetDate);
    }).toList();

    final totalMinutes =
        dayTasks.fold<int>(0, (sum, task) => sum + task.duration);
    if (totalMinutes + duration > settings.dailyMinutesCap) {
      return true;
    }

    final heavyCount = dayTasks.where((task) => task.isHeavy).length;
    if (isHeavy && heavyCount >= settings.maxHeavyTasksPerDay) {
      return true;
    }

    return false;
  }

  Task? _scheduleTaskIntoNextAvailableSlot({
    required Task task,
    required List<Task> tasks,
    DateTime? preferredDate,
  }) {
    final preferences = _ref.read(userPreferencesProvider);
    final settings = _ref.read(plannerSettingsProvider);

    final today = AppDateUtils.dateOnly(DateTime.now());
    final startSearchDate = preferredDate ?? task.date ?? today;
    final transition = preferences.taskTransitionMinutes;
    final dailyLimit = settings.dailyMinutesCap;
    final heavyLimit = settings.maxHeavyTasksPerDay;

    for (int offset = 0; offset < 21; offset++) {
      final day = startSearchDate.add(Duration(days: offset));

      if (preferences.lighterWeekends &&
          (day.weekday == DateTime.saturday ||
              day.weekday == DateTime.sunday) &&
          task.isHeavy) {
        continue;
      }

      final dayTasks = tasks.where((t) {
        if (t.date == null) return false;
        return AppDateUtils.isSameDate(t.date!, day);
      }).toList();

      final totalMinutes = dayTasks.fold<int>(
        0,
        (sum, t) => sum + t.duration,
      );

      if (totalMinutes + task.duration > dailyLimit) {
        continue;
      }

      final heavyCount = dayTasks.where((t) => t.isHeavy).length;
      if (task.isHeavy && heavyCount >= heavyLimit) {
        continue;
      }

      final slot = _findFlexibleSlotForDay(
        day: day,
        dayTasks: dayTasks,
        taskDuration: task.duration,
        taskTransitionMinutes: transition,
        preferences: preferences,
        isHeavy: task.isHeavy,
      );

      if (slot != null) {
        return task.copyWith(
          date: day,
          startTime: slot.$1,
          endTime: slot.$2,
        );
      }

      if (dayTasks.isEmpty) {
        final fallback = _defaultStartForDay(day, preferences, task.isHeavy);
        final end = fallback.add(Duration(minutes: task.duration));
        if (_isWithinWakeSleepBounds(
          start: fallback,
          end: end,
          preferences: preferences,
        )) {
          return task.copyWith(
            date: day,
            startTime: fallback,
            endTime: end,
          );
        }
      }
    }

    return null;
  }

  (DateTime, DateTime)? _findFlexibleSlotForDay({
    required DateTime day,
    required List<Task> dayTasks,
    required int taskDuration,
    required int taskTransitionMinutes,
    required dynamic preferences,
    required bool isHeavy,
  }) {
    final wakeBoundary = DateTime(
      day.year,
      day.month,
      day.day,
      preferences.idealWakeHour,
      preferences.idealWakeMinute,
    ).add(Duration(minutes: preferences.sleepProtectionBufferMinutes));

    final sleepBoundary = DateTime(
      day.year,
      day.month,
      day.day,
      preferences.idealSleepHour,
      preferences.idealSleepMinute,
    ).subtract(Duration(minutes: preferences.sleepProtectionBufferMinutes));

    if (!sleepBoundary.isAfter(wakeBoundary)) {
      return null;
    }

    final sorted = [...dayTasks]
      ..sort((a, b) {
        final aStart = a.startTime;
        final bStart = b.startTime;
        if (aStart != null && bStart != null) return aStart.compareTo(bStart);
        if (aStart != null) return -1;
        if (bStart != null) return 1;
        return a.priority.compareTo(b.priority);
      });

    final timedTasks = sorted.where((t) => t.startTime != null).toList();

    // Preferred anchor:
    // heavy tasks earlier, lighter tasks a bit later
    final preferredAnchor = _defaultStartForDay(day, preferences, isHeavy);
    DateTime cursor = preferredAnchor.isBefore(wakeBoundary)
        ? wakeBoundary
        : preferredAnchor;

    if (timedTasks.isEmpty) {
      final end = cursor.add(Duration(minutes: taskDuration));
      if (_isWithinWakeSleepBounds(
        start: cursor,
        end: end,
        preferences: preferences,
      )) {
        return (cursor, end);
      }
      return null;
    }

    // Try gap before the first task if anchor fits.
    final firstTaskStart = timedTasks.first.startTime!;
    final beforeFirstEnd =
        firstTaskStart.subtract(Duration(minutes: taskTransitionMinutes));
    final anchorEnd = cursor.add(Duration(minutes: taskDuration));

    if (!anchorEnd.isAfter(beforeFirstEnd) &&
        _isWithinWakeSleepBounds(
          start: cursor,
          end: anchorEnd,
          preferences: preferences,
        )) {
      return (cursor, anchorEnd);
    }

    // Scan all gaps.
    cursor = wakeBoundary;

    for (final existing in timedTasks) {
      final existingStart = existing.startTime!;
      final gapEnd =
          existingStart.subtract(Duration(minutes: taskTransitionMinutes));

      // Prefer start at cursor if it can fit.
      final candidateStart = cursor.isBefore(preferredAnchor)
          ? preferredAnchor
          : cursor;
      final candidateEnd =
          candidateStart.add(Duration(minutes: taskDuration));

      if (!candidateEnd.isAfter(gapEnd)) {
        if (_isWithinWakeSleepBounds(
          start: candidateStart,
          end: candidateEnd,
          preferences: preferences,
        )) {
          return (candidateStart, candidateEnd);
        }
      }

      if (existing.endTime != null) {
        cursor = existing.endTime!.add(
          Duration(minutes: taskTransitionMinutes),
        );
      } else {
        cursor = existingStart.add(
          Duration(minutes: existing.duration + taskTransitionMinutes),
        );
      }
    }

    // Final slot after last task.
    final finalStart = cursor.isBefore(preferredAnchor) ? preferredAnchor : cursor;
    final finalEnd = finalStart.add(Duration(minutes: taskDuration));

    if (_isWithinWakeSleepBounds(
      start: finalStart,
      end: finalEnd,
      preferences: preferences,
    )) {
      return (finalStart, finalEnd);
    }

    return null;
  }

  DateTime _defaultStartForDay(DateTime day, dynamic preferences, bool isHeavy) {
    final wake = DateTime(
      day.year,
      day.month,
      day.day,
      preferences.idealWakeHour,
      preferences.idealWakeMinute,
    ).add(Duration(minutes: preferences.sleepProtectionBufferMinutes));

    if (preferences.heavyTasksFirst && isHeavy) {
      return wake.add(const Duration(minutes: 30));
    }

    return wake.add(const Duration(hours: 2));
  }

  bool _isWithinWakeSleepBounds({
    required DateTime start,
    required DateTime end,
    required dynamic preferences,
  }) {
    final day = AppDateUtils.dateOnly(start);

    final wakeBoundary = DateTime(
      day.year,
      day.month,
      day.day,
      preferences.idealWakeHour,
      preferences.idealWakeMinute,
    ).add(Duration(minutes: preferences.sleepProtectionBufferMinutes));

    final sleepBoundary = DateTime(
      day.year,
      day.month,
      day.day,
      preferences.idealSleepHour,
      preferences.idealSleepMinute,
    ).subtract(Duration(minutes: preferences.sleepProtectionBufferMinutes));

    return !start.isBefore(wakeBoundary) && !end.isAfter(sleepBoundary);
  }

  bool _isHeavyTask(String input, int duration) {
    final lower = input.toLowerCase();

    if (duration >= 60) return true;

    if (lower.contains('project') ||
        lower.contains('assignment') ||
        lower.contains('proposal') ||
        lower.contains('draft') ||
        lower.contains('study') ||
        lower.contains('exam') ||
        lower.contains('work')) {
      return true;
    }

    return false;
  }

  int _estimatePriority(String input, bool isHeavy) {
    final lower = input.toLowerCase();

    if (lower.contains('exam') ||
        lower.contains('deadline') ||
        lower.contains('submit') ||
        lower.contains('assignment') ||
        lower.contains('project') ||
        lower.contains('proposal') ||
        lower.contains('class')) {
      return 1;
    }

    if (lower.contains('interview') ||
        lower.contains('appointment') ||
        lower.contains('quiz')) {
      return 1;
    }

    if (isHeavy) return 2;

    return 3;
  }
}