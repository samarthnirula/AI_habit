import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:momentum_app/core/utils/app_date_utils.dart';
import 'package:momentum_app/data/models/task.dart';
import 'package:momentum_app/features/today/state/today_providers.dart';

class AiChatMessage {
  final String text;
  final bool isUser;

  const AiChatMessage({
    required this.text,
    required this.isUser,
  });
}

final aiChatProvider =
    StateNotifierProvider<AiChatNotifier, List<AiChatMessage>>((ref) {
  return AiChatNotifier(ref);
});

class AiChatNotifier extends StateNotifier<List<AiChatMessage>> {
  AiChatNotifier(this._ref)
      : super(const [
          AiChatMessage(
            text:
                'Hey — I’m your Momentum assistant. I can help plan your day, week, and schedule.',
            isUser: false,
          ),
        ]);

  final Ref _ref;

  static const String _baseUrl = 'http://localhost:3000';

  Future<void> clearChat() async {
    state = const [
      AiChatMessage(
        text:
            'Hey — I’m your Momentum assistant. I can help plan your day, week, and schedule.',
        isUser: false,
      ),
    ];
  }

  Future<String?> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;

    state = [
      ...state,
      AiChatMessage(text: trimmed, isUser: true),
    ];

    final deleteReply = await _handleDeleteIntent(trimmed);
    if (deleteReply != null) {
      state = [
        ...state,
        AiChatMessage(text: deleteReply, isUser: false),
      ];
      return deleteReply;
    }

    try {
      final plannerContext = _buildPlannerContext();

      final response = await http.post(
        Uri.parse('$_baseUrl/ai/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'message': trimmed,
          'plannerContext': plannerContext,
        }),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        const reply =
            'I could not reach the AI service right now. Check that your backend is running, then try again.';
        state = [...state, const AiChatMessage(text: reply, isUser: false)];
        return reply;
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;

      final baseReply = (decoded['reply'] as String?)?.trim().isNotEmpty == true
          ? (decoded['reply'] as String).trim()
          : 'Done.';

      final parsedTasks = _parseAiTasks(decoded['tasks']);

      if (parsedTasks.isNotEmpty) {
final result =
    await _ref.read(todayTasksProvider.notifier).addTasksSmartly(parsedTasks);
        final taskLines = parsedTasks.take(8).map((task) {
          final dateLabel = task.date == null
              ? 'Inbox'
              : AppDateUtils.shortDateLabel(task.date!);
          final timeLabel =
              task.startTime == null ? '' : ' • ${_formatTime(task.startTime!)}';
          return '- ${task.title} — $dateLabel$timeLabel';
        }).join('\n');

        final fullReply =
            '$baseReply\n\nAdded **${parsedTasks.length}** task${parsedTasks.length == 1 ? '' : 's'}.\n\n$taskLines';

        state = [
          ...state,
          AiChatMessage(text: fullReply, isUser: false),
        ];
        return fullReply;
      }

      state = [
        ...state,
        AiChatMessage(text: baseReply, isUser: false),
      ];
      return baseReply;
    } catch (_) {
      const reply =
          'I could not reach the AI service right now. Check that your backend is running, then try again.';
      state = [...state, const AiChatMessage(text: reply, isUser: false)];
      return reply;
    }
  }

  List<Task> _parseAiTasks(dynamic tasksRaw) {
    if (tasksRaw is! List) return [];

    final now = DateTime.now();
    final parsed = <Task>[];

    for (final item in tasksRaw) {
      if (item is! Map) continue;

      final map = Map<String, dynamic>.from(item);

      final title = (map['title'] as String?)?.trim();
      if (title == null || title.isEmpty) continue;

      final day = (map['day'] as String?)?.trim();
      final time = (map['time'] as String?)?.trim();
      final durationMinutes = _safeDuration(map['durationMinutes']);
      final repeat = ((map['repeat'] as String?) ?? 'once').trim().toLowerCase();
      final weeks = _safeWeeks(map['weeks']);
      final daysOfWeek = _safeDaysOfWeek(map['daysOfWeek']);

      parsed.addAll(
        _expandTaskInstances(
          now: now,
          title: title,
          day: day,
          time: time,
          durationMinutes: durationMinutes,
          repeat: repeat,
          daysOfWeek: daysOfWeek,
          weeks: weeks,
        ),
      );
    }

    return parsed;
  }

  List<Task> _expandTaskInstances({
    required DateTime now,
    required String title,
    required String? day,
    required String? time,
    required int durationMinutes,
    required String repeat,
    required List<String> daysOfWeek,
    required int weeks,
  }) {
    switch (repeat) {
      case 'daily':
        return _buildDailyTasks(
          now: now,
          title: title,
          time: time,
          durationMinutes: durationMinutes,
          totalDays: weeks * 7,
        );
      case 'weekdays':
        return _buildSpecificWeekdayTasks(
          now: now,
          title: title,
          time: time,
          durationMinutes: durationMinutes,
          weekdays: const [
            DateTime.monday,
            DateTime.tuesday,
            DateTime.wednesday,
            DateTime.thursday,
            DateTime.friday,
          ],
          weeks: weeks,
        );
      case 'weekends':
        return _buildSpecificWeekdayTasks(
          now: now,
          title: title,
          time: time,
          durationMinutes: durationMinutes,
          weekdays: const [
            DateTime.saturday,
            DateTime.sunday,
          ],
          weeks: weeks,
        );
      case 'weekly':
        final weekdayInts = daysOfWeek
            .map(_weekdayFromLabel)
            .whereType<int>()
            .toList();
        if (weekdayInts.isEmpty) {
          final fallback = _resolveDayToDate(day, now);
          return _singleTask(
            title: title,
            date: fallback,
            time: time,
            durationMinutes: durationMinutes,
          );
        }
        return _buildSpecificWeekdayTasks(
          now: now,
          title: title,
          time: time,
          durationMinutes: durationMinutes,
          weekdays: weekdayInts,
          weeks: weeks,
        );
      case 'once':
      default:
        final date = _resolveDayToDate(day, now);
        return _singleTask(
          title: title,
          date: date,
          time: time,
          durationMinutes: durationMinutes,
        );
    }
  }

  List<Task> _singleTask({
    required String title,
    required DateTime? date,
    required String? time,
    required int durationMinutes,
  }) {
    final start = _resolveStartTime(date, time);
    final end =
        start == null ? null : start.add(Duration(minutes: durationMinutes));
    final isHeavy = durationMinutes >= 60;

    return [
      Task(
        id: _newTaskId(),
        title: title,
        completed: false,
        duration: durationMinutes,
        date: date == null ? null : AppDateUtils.dateOnly(date),
        startTime: start,
        endTime: end,
        isHeavy: isHeavy,
        source: 'ai',
        priority: _estimatePriority(title, isHeavy),
      ),
    ];
  }

  List<Task> _buildDailyTasks({
    required DateTime now,
    required String title,
    required String? time,
    required int durationMinutes,
    required int totalDays,
  }) {
    final today = AppDateUtils.dateOnly(now);
    final tasks = <Task>[];

    for (int i = 0; i < totalDays; i++) {
      final date = today.add(Duration(days: i));
      tasks.addAll(
        _singleTask(
          title: title,
          date: date,
          time: time,
          durationMinutes: durationMinutes,
        ),
      );
    }

    return tasks;
  }

  List<Task> _buildSpecificWeekdayTasks({
    required DateTime now,
    required String title,
    required String? time,
    required int durationMinutes,
    required List<int> weekdays,
    required int weeks,
  }) {
    final today = AppDateUtils.dateOnly(now);
    final tasks = <Task>[];

    for (int week = 0; week < weeks; week++) {
      for (final weekday in weekdays) {
        final base = AppDateUtils.nextWeekday(weekday);
        final date = base.add(Duration(days: week * 7));

        if (date.isBefore(today)) continue;

        tasks.addAll(
          _singleTask(
            title: title,
            date: date,
            time: time,
            durationMinutes: durationMinutes,
          ),
        );
      }
    }

    return tasks;
  }

  int _safeDuration(dynamic raw) {
    if (raw is int && raw > 0) return raw;
    if (raw is double && raw > 0) return raw.round();
    return 30;
  }

  int _safeWeeks(dynamic raw) {
    if (raw is int && raw > 0) return raw;
    if (raw is double && raw > 0) return raw.round();
    return 1;
  }

  List<String> _safeDaysOfWeek(dynamic raw) {
    if (raw is! List) return [];
    return raw.whereType<String>().map((e) => e.trim()).toList();
  }

  DateTime? _resolveDayToDate(String? day, DateTime now) {
    if (day == null || day.isEmpty) return null;

    final value = day.toLowerCase().trim();
    final today = AppDateUtils.dateOnly(now);

    if (value == 'today') return today;
    if (value == 'tomorrow') return today.add(const Duration(days: 1));

    final weekday = _weekdayFromLabel(value);
    if (weekday != null) {
      return AppDateUtils.nextWeekday(weekday);
    }

    return null;
  }

  int? _weekdayFromLabel(String value) {
    switch (value.toLowerCase()) {
      case 'monday':
        return DateTime.monday;
      case 'tuesday':
        return DateTime.tuesday;
      case 'wednesday':
        return DateTime.wednesday;
      case 'thursday':
        return DateTime.thursday;
      case 'friday':
        return DateTime.friday;
      case 'saturday':
        return DateTime.saturday;
      case 'sunday':
        return DateTime.sunday;
      default:
        return null;
    }
  }

  DateTime? _resolveStartTime(DateTime? date, String? time) {
    if (date == null ||
        time == null ||
        time.isEmpty ||
        time.toLowerCase() == 'null') {
      return null;
    }

    final normalized = time.trim().toUpperCase();
    final match =
        RegExp(r'^(\d{1,2})(?::(\d{2}))?\s*(AM|PM)$').firstMatch(normalized);
    if (match == null) return null;

    int hour = int.parse(match.group(1)!);
    final minute = int.tryParse(match.group(2) ?? '0') ?? 0;
    final period = match.group(3)!;

    if (period == 'AM') {
      if (hour == 12) hour = 0;
    } else {
      if (hour != 12) hour += 12;
    }

    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  String _buildPlannerContext() {
    final tasks = _ref.read(todayTasksProvider);

    if (tasks.isEmpty) return 'No current tasks.';

    return tasks.map((task) {
      final dateLabel =
          task.date == null ? 'Inbox' : AppDateUtils.shortDateLabel(task.date!);

      String timeLabel = '';
      if (task.startTime != null && task.endTime != null) {
        timeLabel = ' | ${_formatTime(task.startTime!)}-${_formatTime(task.endTime!)}';
      } else if (task.startTime != null) {
        timeLabel = ' | ${_formatTime(task.startTime!)}';
      }

      return '- ${task.title} | $dateLabel$timeLabel | ${task.duration}m | completed=${task.completed}';
    }).join('\n');
  }

  String _formatTime(DateTime value) {
    final hour =
        value.hour > 12 ? value.hour - 12 : value.hour == 0 ? 12 : value.hour;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  int _estimatePriority(String input, bool isHeavy) {
    final lower = input.toLowerCase();

    if (lower.contains('exam') ||
        lower.contains('deadline') ||
        lower.contains('submit') ||
        lower.contains('assignment') ||
        lower.contains('project') ||
        lower.contains('proposal')) {
      return 1;
    }

    if (lower.contains('interview') ||
        lower.contains('appointment') ||
        lower.contains('quiz') ||
        lower.contains('class')) {
      return 1;
    }

    if (isHeavy) return 2;
    return 3;
  }

  String _newTaskId() {
    return '${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecondsSinceEpoch}';
  }

  Future<String?> _handleDeleteIntent(String input) async {
    final lower = input.toLowerCase();

    final wantsDelete = _containsAny(lower, const [
      'delete',
      'remove',
      'clear',
      'wipe',
      'erase',
      'get rid of',
      'cancel all',
      'take off',
    ]);

    if (!wantsDelete) return null;

    final tasksNotifier = _ref.read(todayTasksProvider.notifier);
    final now = AppDateUtils.dateOnly(DateTime.now());

    if (_containsAny(lower, const [
      'everything',
      'all tasks',
      'my schedule',
      'the schedule',
      'entire schedule',
      'whole schedule',
    ])) {
      if (_containsAny(lower, const ['this week'])) {
        final range = _thisWeekRange(now);
        final removed = await tasksNotifier.deleteTasksInRange(
          start: range.$1,
          end: range.$2,
        );
        return _deleteReply(removed, 'this week');
      }

      if (_containsAny(lower, const ['next week'])) {
        final range = _nextWeekRange(now);
        final removed = await tasksNotifier.deleteTasksInRange(
          start: range.$1,
          end: range.$2,
        );
        return _deleteReply(removed, 'next week');
      }

      if (_containsAny(lower, const ['today'])) {
        final removed = await tasksNotifier.deleteTasksForSingleDate(now);
        return _deleteReply(removed, 'today');
      }

      if (_containsAny(lower, const ['tomorrow'])) {
        final tomorrow = now.add(const Duration(days: 1));
        final removed = await tasksNotifier.deleteTasksForSingleDate(tomorrow);
        return _deleteReply(removed, 'tomorrow');
      }

      final removed = await tasksNotifier.deleteAllScheduledTasks();
      return _deleteReply(removed, 'your schedule');
    }

    if (_containsAny(lower, const ['this week'])) {
      final range = _thisWeekRange(now);
      final removed = await tasksNotifier.deleteTasksInRange(
        start: range.$1,
        end: range.$2,
      );
      return _deleteReply(removed, 'this week');
    }

    if (_containsAny(lower, const ['next week'])) {
      final range = _nextWeekRange(now);
      final removed = await tasksNotifier.deleteTasksInRange(
        start: range.$1,
        end: range.$2,
      );
      return _deleteReply(removed, 'next week');
    }

    if (_containsAny(lower, const ['today'])) {
      final removed = await tasksNotifier.deleteTasksForSingleDate(now);
      return _deleteReply(removed, 'today');
    }

    if (_containsAny(lower, const ['tomorrow'])) {
      final tomorrow = now.add(const Duration(days: 1));
      final removed = await tasksNotifier.deleteTasksForSingleDate(tomorrow);
      return _deleteReply(removed, 'tomorrow');
    }

    if (_containsAny(lower, const ['everything', 'all', 'all tasks'])) {
      final removed = await tasksNotifier.deleteAllTasks();
      return _deleteReply(removed, 'everything');
    }

    return null;
  }

  bool _containsAny(String input, List<String> phrases) {
    for (final phrase in phrases) {
      if (input.contains(phrase)) return true;
    }
    return false;
  }

  (DateTime, DateTime) _thisWeekRange(DateTime today) {
    final start = today.subtract(Duration(days: today.weekday - 1));
    final end = start.add(const Duration(days: 6));
    return (AppDateUtils.dateOnly(start), AppDateUtils.dateOnly(end));
  }

  (DateTime, DateTime) _nextWeekRange(DateTime today) {
    final thisWeek = _thisWeekRange(today);
    final start = thisWeek.$1.add(const Duration(days: 7));
    final end = thisWeek.$2.add(const Duration(days: 7));
    return (AppDateUtils.dateOnly(start), AppDateUtils.dateOnly(end));
  }

  String _deleteReply(int removed, String scope) {
    if (removed <= 0) {
      return 'Nothing to delete from **$scope**.';
    }
    if (removed == 1) {
      return 'Deleted **1 task** from **$scope**.';
    }
    return 'Deleted **$removed tasks** from **$scope**.';
  }
}