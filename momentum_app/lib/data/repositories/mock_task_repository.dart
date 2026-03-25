import 'package:momentum_app/core/utils/app_date_utils.dart';
import 'package:momentum_app/data/models/task.dart';

class MockTaskRepository {
  List<Task> getTodayTasks() {
    final today = AppDateUtils.dateOnly(DateTime.now());

    return [
      Task(
        id: '1',
        title: 'Finish project proposal',
        completed: false,
        duration: 45,
        date: today,
        startTime: null,
        endTime: null,
        isHeavy: true,
        source: 'manual',
        priority: 1,
      ),
      Task(
        id: '2',
        title: 'Workout for 30 minutes',
        completed: false,
        duration: 30,
        date: today,
        startTime: null,
        endTime: null,
        isHeavy: false,
        source: 'manual',
        priority: 2,
      ),
      Task(
        id: '3',
        title: 'Review study notes',
        completed: true,
        duration: 20,
        date: today,
        startTime: null,
        endTime: null,
        isHeavy: false,
        source: 'manual',
        priority: 2,
      ),
    ];
  }
}