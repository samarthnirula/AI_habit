import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/utils/local_storage.dart';
import 'package:momentum_app/core/utils/app_date_utils.dart';
import 'package:momentum_app/data/models/planner_settings.dart';
import 'package:momentum_app/data/models/task.dart';
import 'package:momentum_app/data/repositories/mock_task_repository.dart';

class TodayTasksNotifier extends StateNotifier<List<Task>> {
  final MockTaskRepository _repository;
  final LocalStorage _localStorage;
  final PlannerSettings Function() _getPlannerSettings;

  TodayTasksNotifier(
    this._repository,
    this._localStorage,
    this._getPlannerSettings,
  ) : super(_repository.getTodayTasks()) {
    loadTasks();
  }

  Future<void> loadTasks() async {
    final savedTasks = await _localStorage.loadTasks();
    if (savedTasks != null) {
      state = savedTasks;
      await autoRescheduleUnfinishedTasks();
    }
  }

  Future<void> autoRescheduleUnfinishedTasks() async {
    final settings = _getPlannerSettings();
    final today = AppDateUtils.dateOnly(DateTime.now());
    final tasks = [...state];

    final completedTasks = tasks.where((task) => task.completed).toList();
    final inboxTasks =
        tasks.where((task) => !task.completed && task.date == null).toList();

    final overdueTasks = tasks
        .where(
          (task) =>
              !task.completed &&
              task.date != null &&
              task.date!.isBefore(today),
        )
        .toList();

    final activeScheduledTasks = tasks
        .where(
          (task) =>
              !task.completed &&
              task.date != null &&
              !task.date!.isBefore(today),
        )
        .toList();

    if (overdueTasks.isEmpty) {
      return;
    }

    final horizonDates =
        List.generate(7, (index) => today.add(Duration(days: index)));

    final buckets = horizonDates
        .map(
          (date) => _DateBucket(
            date: date,
            tasks: [],
            usedMinutes: 0,
            heavyCount: 0,
          ),
        )
        .toList();

    for (final task in activeScheduledTasks) {
      final bucket = buckets
          .where((b) => AppDateUtils.isSameDate(b.date, task.date!))
          .cast<_DateBucket?>()
          .firstWhere(
            (b) => b != null,
            orElse: () => null,
          );

      if (bucket != null) {
        bucket.tasks.add(task);
        bucket.usedMinutes += task.duration;
        if (task.isHeavy) {
          bucket.heavyCount += 1;
        }
      }
    }

    final rescheduled = <Task>[];

    for (final task in overdueTasks) {
      bool placed = false;

      for (final bucket in buckets) {
        final exceedsMinutes =
            bucket.usedMinutes + task.duration > settings.dailyMinutesCap;
        final exceedsHeavy =
            task.isHeavy && bucket.heavyCount >= settings.maxHeavyTasksPerDay;

        if (!exceedsMinutes && !exceedsHeavy) {
          final movedTask = Task(
            id: task.id,
            title: task.title,
            completed: false,
            duration: task.duration,
            date: bucket.date,
            startTime: task.startTime == null
                ? null
                : DateTime(
                    bucket.date.year,
                    bucket.date.month,
                    bucket.date.day,
                    task.startTime!.hour,
                    task.startTime!.minute,
                  ),
            endTime: task.endTime == null
                ? null
                : DateTime(
                    bucket.date.year,
                    bucket.date.month,
                    bucket.date.day,
                    task.endTime!.hour,
                    task.endTime!.minute,
                  ),
            isHeavy: task.isHeavy,
            source: task.source,
            priority: task.priority,
          );

          bucket.tasks.add(movedTask);
          bucket.usedMinutes += movedTask.duration;
          if (movedTask.isHeavy) {
            bucket.heavyCount += 1;
          }

          rescheduled.add(movedTask);
          placed = true;
          break;
        }
      }

      if (!placed) {
        final fallback = buckets.reduce(
          (a, b) => a.usedMinutes <= b.usedMinutes ? a : b,
        );

        final movedTask = Task(
          id: task.id,
          title: task.title,
          completed: false,
          duration: task.duration,
          date: fallback.date,
          startTime: task.startTime == null
              ? null
              : DateTime(
                  fallback.date.year,
                  fallback.date.month,
                  fallback.date.day,
                  task.startTime!.hour,
                  task.startTime!.minute,
                ),
          endTime: task.endTime == null
              ? null
              : DateTime(
                  fallback.date.year,
                  fallback.date.month,
                  fallback.date.day,
                  task.endTime!.hour,
                  task.endTime!.minute,
                ),
          isHeavy: task.isHeavy,
          source: task.source,
          priority: task.priority,
        );

        fallback.tasks.add(movedTask);
        fallback.usedMinutes += movedTask.duration;
        if (movedTask.isHeavy) {
          fallback.heavyCount += 1;
        }

        rescheduled.add(movedTask);
      }
    }

    state = [
      ...completedTasks,
      ...inboxTasks,
      ...activeScheduledTasks,
      ...rescheduled,
    ];

    await _localStorage.saveTasks(state);
  }

  Future<int> scheduleInboxTasks() async {
    final settings = _getPlannerSettings();
    final today = AppDateUtils.dateOnly(DateTime.now());

    final inboxTasks = state.where((task) => task.date == null).toList();
    if (inboxTasks.isEmpty) {
      return 0;
    }

    final scheduledTasks = state.where((task) => task.date != null).toList();

    final horizonDates =
        List.generate(7, (index) => today.add(Duration(days: index)));

    final buckets = horizonDates
        .map(
          (date) => _DateBucket(
            date: date,
            tasks: [],
            usedMinutes: 0,
            heavyCount: 0,
          ),
        )
        .toList();

    for (final task in scheduledTasks) {
      final bucket = buckets
          .where((b) => AppDateUtils.isSameDate(b.date, task.date!))
          .cast<_DateBucket?>()
          .firstWhere(
            (b) => b != null,
            orElse: () => null,
          );

      if (bucket != null) {
        bucket.tasks.add(task);
        bucket.usedMinutes += task.duration;
        if (task.isHeavy) {
          bucket.heavyCount += 1;
        }
      }
    }

    final newlyScheduled = <Task>[];

    for (final task in inboxTasks) {
      bool placed = false;

      for (final bucket in buckets) {
        final exceedsMinutes =
            bucket.usedMinutes + task.duration > settings.dailyMinutesCap;
        final exceedsHeavy =
            task.isHeavy && bucket.heavyCount >= settings.maxHeavyTasksPerDay;

        if (!exceedsMinutes && !exceedsHeavy) {
          final scheduledTask = Task(
            id: task.id,
            title: task.title,
            completed: task.completed,
            duration: task.duration,
            date: bucket.date,
            startTime: task.startTime == null
                ? null
                : DateTime(
                    bucket.date.year,
                    bucket.date.month,
                    bucket.date.day,
                    task.startTime!.hour,
                    task.startTime!.minute,
                  ),
            endTime: task.endTime == null
                ? null
                : DateTime(
                    bucket.date.year,
                    bucket.date.month,
                    bucket.date.day,
                    task.endTime!.hour,
                    task.endTime!.minute,
                  ),
            isHeavy: task.isHeavy,
            source: task.source,
            priority: task.priority,
          );

          bucket.tasks.add(scheduledTask);
          bucket.usedMinutes += scheduledTask.duration;
          if (scheduledTask.isHeavy) {
            bucket.heavyCount += 1;
          }

          newlyScheduled.add(scheduledTask);
          placed = true;
          break;
        }
      }

      if (!placed) {
        final fallback = buckets.reduce(
          (a, b) => a.usedMinutes <= b.usedMinutes ? a : b,
        );

        final scheduledTask = Task(
          id: task.id,
          title: task.title,
          completed: task.completed,
          duration: task.duration,
          date: fallback.date,
          startTime: task.startTime == null
              ? null
              : DateTime(
                  fallback.date.year,
                  fallback.date.month,
                  fallback.date.day,
                  task.startTime!.hour,
                  task.startTime!.minute,
                ),
          endTime: task.endTime == null
              ? null
              : DateTime(
                  fallback.date.year,
                  fallback.date.month,
                  fallback.date.day,
                  task.endTime!.hour,
                  task.endTime!.minute,
                ),
          isHeavy: task.isHeavy,
          source: task.source,
          priority: task.priority,
        );

        fallback.tasks.add(scheduledTask);
        fallback.usedMinutes += scheduledTask.duration;
        if (scheduledTask.isHeavy) {
          fallback.heavyCount += 1;
        }

        newlyScheduled.add(scheduledTask);
      }
    }

    state = [
      ...scheduledTasks,
      ...newlyScheduled,
    ];

    await _localStorage.saveTasks(state);
    return newlyScheduled.length;
  }

  int totalMinutesForDate(DateTime date, {String? excludingTaskId}) {
    return state
        .where(
          (task) =>
              task.date != null &&
              AppDateUtils.isSameDate(task.date!, date) &&
              task.id != excludingTaskId,
        )
        .fold(0, (sum, task) => sum + task.duration);
  }

  int heavyTasksForDate(DateTime date, {String? excludingTaskId}) {
    return state
        .where(
          (task) =>
              task.date != null &&
              AppDateUtils.isSameDate(task.date!, date) &&
              task.id != excludingTaskId &&
              task.isHeavy,
        )
        .length;
  }

  bool wouldExceedDateLimit({
    required DateTime date,
    required int duration,
    required bool isHeavy,
    String? excludingTaskId,
  }) {
    final settings = _getPlannerSettings();
    final normalized = AppDateUtils.dateOnly(date);

    final minutes = totalMinutesForDate(
      normalized,
      excludingTaskId: excludingTaskId,
    );
    final heavyCount = heavyTasksForDate(
      normalized,
      excludingTaskId: excludingTaskId,
    );

    final exceedsMinutes = minutes + duration > settings.dailyMinutesCap;
    final exceedsHeavy = isHeavy && heavyCount >= settings.maxHeavyTasksPerDay;

    return exceedsMinutes || exceedsHeavy;
  }

  Future<void> moveTaskToDate({
    required String taskId,
    required DateTime? newDate,
  }) async {
    state = state.map((task) {
      if (task.id == taskId) {
        return Task(
          id: task.id,
          title: task.title,
          completed: task.completed,
          duration: task.duration,
          date: newDate == null ? null : AppDateUtils.dateOnly(newDate),
          startTime: task.startTime == null || newDate == null
              ? task.startTime == null
                  ? null
                  : DateTime(
                      AppDateUtils.dateOnly(DateTime.now()).year,
                      AppDateUtils.dateOnly(DateTime.now()).month,
                      AppDateUtils.dateOnly(DateTime.now()).day,
                      task.startTime!.hour,
                      task.startTime!.minute,
                    )
              : DateTime(
                  newDate.year,
                  newDate.month,
                  newDate.day,
                  task.startTime!.hour,
                  task.startTime!.minute,
                ),
          endTime: task.endTime == null || newDate == null
              ? task.endTime == null
                  ? null
                  : DateTime(
                      AppDateUtils.dateOnly(DateTime.now()).year,
                      AppDateUtils.dateOnly(DateTime.now()).month,
                      AppDateUtils.dateOnly(DateTime.now()).day,
                      task.endTime!.hour,
                      task.endTime!.minute,
                    )
              : DateTime(
                  newDate.year,
                  newDate.month,
                  newDate.day,
                  task.endTime!.hour,
                  task.endTime!.minute,
                ),
          isHeavy: task.isHeavy,
          source: task.source,
          priority: task.priority,
        );
      }
      return task;
    }).toList();

    await _localStorage.saveTasks(state);
  }

  Future<void> toggleTask(String taskId) async {
    state = state.map((task) {
      if (task.id == taskId) {
        return Task(
          id: task.id,
          title: task.title,
          completed: !task.completed,
          duration: task.duration,
          date: task.date,
          startTime: task.startTime,
          endTime: task.endTime,
          isHeavy: task.isHeavy,
          source: task.source,
          priority: task.priority,
        );
      }
      return task;
    }).toList();

    await _localStorage.saveTasks(state);
  }

  Future<void> addTask({
    required String title,
    required int duration,
    DateTime? date,
  }) async {
    final normalizedDate = date == null ? null : AppDateUtils.dateOnly(date);

    final newTask = Task(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      completed: false,
      duration: duration,
      date: normalizedDate,
      startTime: null,
      endTime: null,
      isHeavy: duration >= 60,
      source: 'manual',
      priority: duration >= 60 ? 2 : 3,
    );

    state = [...state, newTask];
    await _localStorage.saveTasks(state);
  }

  Future<void> addTasks(List<Task> tasks) async {
    state = [...state, ...tasks];
    await _localStorage.saveTasks(state);
  }

  Future<void> editTask({
    required String taskId,
    required String title,
    required int duration,
    DateTime? date,
  }) async {
    final normalizedDate = date == null ? null : AppDateUtils.dateOnly(date);

    state = state.map((task) {
      if (task.id == taskId) {
        return Task(
          id: task.id,
          title: title,
          completed: task.completed,
          duration: duration,
          date: normalizedDate,
          startTime: normalizedDate == null || task.startTime == null
              ? task.startTime
              : DateTime(
                  normalizedDate.year,
                  normalizedDate.month,
                  normalizedDate.day,
                  task.startTime!.hour,
                  task.startTime!.minute,
                ),
          endTime: normalizedDate == null || task.endTime == null
              ? task.endTime
              : DateTime(
                  normalizedDate.year,
                  normalizedDate.month,
                  normalizedDate.day,
                  task.endTime!.hour,
                  task.endTime!.minute,
                ),
          isHeavy: duration >= 60,
          source: task.source,
          priority: task.priority,
        );
      }
      return task;
    }).toList();

    await _localStorage.saveTasks(state);
  }

  Future<void> deleteTask(String taskId) async {
    state = state.where((task) => task.id != taskId).toList();
    await _localStorage.saveTasks(state);
  }
}

class _DateBucket {
  final DateTime date;
  final List<Task> tasks;
  int usedMinutes;
  int heavyCount;

  _DateBucket({
    required this.date,
    required this.tasks,
    required this.usedMinutes,
    required this.heavyCount,
  });
}