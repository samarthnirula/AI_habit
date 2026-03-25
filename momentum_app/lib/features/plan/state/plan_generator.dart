import 'dart:math';

import 'package:momentum_app/core/utils/app_date_utils.dart';
import 'package:momentum_app/data/models/task.dart';

class PlanGenerator {
  static const int recurringWeeksToGenerate = 8;

  List<Task> generateFromBrainDump(String input) {
    final normalizedInput = _normalizeInput(input);

    if (normalizedInput.trim().isEmpty) {
      return [];
    }

    final rawParts = _splitIntoRawParts(normalizedInput);
    final expandedDrafts = <_ParsedDraft>[];

    for (final raw in rawParts) {
      final cleanedRaw = _removeLeadingFillerWords(raw);

      if (cleanedRaw.isEmpty) continue;

      final segments = _splitIntoRuleSegments(cleanedRaw);
      String? inheritedTitle;

      for (final segment in segments) {
        final normalized = _removeLeadingFillerWords(segment);

        if (normalized.isEmpty) continue;

        final repeatCount = _extractRepeatCount(normalized);
        final explicitDuration = _extractExplicitDuration(normalized);
        final relativeDate = _extractRelativeDate(normalized);
        final explicitDate = _extractExplicitDate(normalized);
        final recurringPattern = _extractRecurringPattern(normalized);
        final explicitWeekday = _extractWeekday(normalized);
        final expandedWeekdays = _extractWeekdayGroup(normalized);
        final weekBucket = _extractWeekBucket(normalized);

        final timeRange = _extractTimeRange(normalized);
        final singleTime =
            timeRange == null ? _extractSingleTime(normalized) : null;
        final deadlineTime = timeRange == null && singleTime == null
            ? _extractDeadlineTime(normalized)
            : null;

        var cleanedTitle = _cleanTaskTitle(normalized);

        if (cleanedTitle.isEmpty && inheritedTitle != null) {
          cleanedTitle = inheritedTitle;
        }

        if (cleanedTitle.isEmpty) continue;

        inheritedTitle = cleanedTitle;

        final baseDuration =
            explicitDuration ?? _estimateDuration(cleanedTitle);
        final isHeavy = _isHeavyTask(cleanedTitle, baseDuration);
        final priority = _estimatePriority(cleanedTitle, isHeavy);

        final dates = <DateTime?>[];

        if (relativeDate != null) {
          dates.add(relativeDate);
        } else if (explicitDate != null) {
          dates.add(explicitDate);
        } else if (recurringPattern != null) {
          dates.addAll(_expandRecurringPattern(recurringPattern));
        } else if (expandedWeekdays.isNotEmpty) {
          for (final weekday in expandedWeekdays) {
            if (weekBucket == _WeekBucket.nextWeek) {
              dates.add(_nextWeekdayAfterThisWeek(weekday, DateTime.now()));
            } else if (weekBucket == _WeekBucket.weekAfterNext) {
              final nextWeek =
                  _nextWeekdayAfterThisWeek(weekday, DateTime.now());
              dates.add(nextWeek.add(const Duration(days: 7)));
            } else {
              dates.add(AppDateUtils.nextWeekday(weekday));
            }
          }
        } else if (explicitWeekday != null) {
          if (weekBucket == _WeekBucket.nextWeek) {
            dates.add(_nextWeekdayAfterThisWeek(explicitWeekday, DateTime.now()));
          } else if (weekBucket == _WeekBucket.weekAfterNext) {
            final nextWeek =
                _nextWeekdayAfterThisWeek(explicitWeekday, DateTime.now());
            dates.add(nextWeek.add(const Duration(days: 7)));
          } else {
            dates.add(AppDateUtils.nextWeekday(explicitWeekday));
          }
        } else if (weekBucket == _WeekBucket.nextWeek ||
            weekBucket == _WeekBucket.weekAfterNext) {
          // vague future request -> inbox
          dates.add(null);
        } else if (deadlineTime != null) {
          // "finish gym by 6pm" -> if no date given, assume today
          dates.add(AppDateUtils.dateOnly(DateTime.now()));
        } else {
          dates.add(null);
        }

        for (final resolvedDate in dates) {
          DateTime? startTime;
          DateTime? endTime;
          int? durationFromTime;

          if (timeRange != null && resolvedDate != null) {
            startTime = DateTime(
              resolvedDate.year,
              resolvedDate.month,
              resolvedDate.day,
              timeRange.startHour,
              timeRange.startMinute,
            );

            endTime = DateTime(
              resolvedDate.year,
              resolvedDate.month,
              resolvedDate.day,
              timeRange.endHour,
              timeRange.endMinute,
            );

            if (!endTime.isAfter(startTime)) {
              endTime = endTime.add(const Duration(hours: 12));
            }

            durationFromTime = endTime.difference(startTime).inMinutes;
          } else if (singleTime != null && resolvedDate != null) {
            startTime = DateTime(
              resolvedDate.year,
              resolvedDate.month,
              resolvedDate.day,
              singleTime.hour,
              singleTime.minute,
            );

            endTime = startTime.add(Duration(minutes: baseDuration));
            durationFromTime = baseDuration;
          } else if (deadlineTime != null && resolvedDate != null) {
            endTime = DateTime(
              resolvedDate.year,
              resolvedDate.month,
              resolvedDate.day,
              deadlineTime.hour,
              deadlineTime.minute,
            );
            startTime = endTime.subtract(Duration(minutes: baseDuration));
            durationFromTime = baseDuration;
          } else if (resolvedDate != null) {
            final autoSlot = _inferAutomaticTimeSlot(
              title: cleanedTitle,
              date: resolvedDate,
              durationMinutes: baseDuration,
            );

            if (autoSlot != null) {
              startTime = autoSlot.$1;
              endTime = autoSlot.$2;
              durationFromTime = baseDuration;
            }
          }

          final finalDuration =
              durationFromTime ?? explicitDuration ?? _estimateDuration(cleanedTitle);

          if (repeatCount > 1 && dates.length == 1) {
            for (int i = 1; i <= repeatCount; i++) {
              expandedDrafts.add(
                _ParsedDraft(
                  title: '${_capitalize(cleanedTitle)} session $i',
                  duration: finalDuration,
                  isHeavy: isHeavy,
                  date: resolvedDate,
                  startTime: startTime,
                  endTime: endTime,
                  priority: priority,
                ),
              );
            }
          } else {
            expandedDrafts.add(
              _ParsedDraft(
                title: _capitalize(cleanedTitle),
                duration: finalDuration,
                isHeavy: isHeavy,
                date: resolvedDate,
                startTime: startTime,
                endTime: endTime,
                priority: priority,
              ),
            );
          }
        }
      }
    }

    return expandedDrafts.map((draft) {
      return Task(
        id:
            '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}',
        title: draft.title,
        completed: false,
        duration: draft.duration,
        date: draft.date,
        startTime: draft.startTime,
        endTime: draft.endTime,
        isHeavy: draft.isHeavy,
        source: 'planned',
        priority: draft.priority,
      );
    }).toList();
  }

  String _normalizeInput(String input) {
    var text = input.trim();

    final replacements = <String, String>{
      'everyday': 'every day',
      'everday': 'every day',
      'evryday': 'every day',
      'work out': 'workout',
      'studing': 'studying',
      'scheudle': 'schedule',
      'scheduele': 'schedule',
      'calss': 'class',
      'tmrw': 'tomorrow',
      'tmr': 'tomorrow',
      'mon-fri': 'monday-friday',
      'm-f': 'monday-friday',
      'sat-sun': 'saturday-sunday',
      'byh ': 'by ',
    };

    replacements.forEach((key, value) {
      text = text.replaceAll(RegExp(key, caseSensitive: false), value);
    });

    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text;
  }

  List<String> _splitIntoRawParts(String input) {
    final cleaned = input
        .replaceAll(RegExp(r'[•]'), '\n')
        .replaceAll(RegExp(r'\band then\b', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'\bthen\b', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'\balso\b', caseSensitive: false), '\n');

    return cleaned
        .split(RegExp(r'[\n;]|(?<=[.!?])\s+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  List<String> _splitIntoRuleSegments(String input) {
    final lower = input.toLowerCase();
    final segments = <String>[];

    int start = 0;
    int index = 0;

    while (true) {
      final andIndex = lower.indexOf(' and ', index);
      if (andIndex == -1) {
        final tail = input.substring(start).trim();
        if (tail.isNotEmpty) {
          segments.add(tail);
        }
        break;
      }

      final right = input.substring(andIndex + 5).trim();

      if (_looksLikeNewRule(right)) {
        final leftSegment = input.substring(start, andIndex).trim();
        if (leftSegment.isNotEmpty) {
          segments.add(leftSegment);
        }
        start = andIndex + 5;
      }

      index = andIndex + 5;
    }

    return segments;
  }

  bool _looksLikeNewRule(String text) {
    final lower = text.toLowerCase();

    if (_extractTimeRange(lower) != null) return true;
    if (_extractSingleTime(lower) != null) return true;
    if (_extractDeadlineTime(lower) != null) return true;
    if (_extractRelativeDate(lower) != null) return true;
    if (_extractRecurringPattern(lower) != null) return true;
    if (_extractWeekBucket(lower) != null) return true;

    if (RegExp(
      r'^(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
    ).hasMatch(lower)) {
      return true;
    }

    if (RegExp(
      r'^next\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
    ).hasMatch(lower)) {
      return true;
    }

    if (RegExp(
      r'^(study|workout|gym|work|class|meeting|review|practice|assignment|exam)\b',
    ).hasMatch(lower)) {
      return true;
    }

    return false;
  }

  String _removeLeadingFillerWords(String input) {
    var text = input.toLowerCase().trim();

    const fillers = [
      'hi ',
      'hello ',
      'hey ',
      'yo ',
      'then ',
      'also ',
      'please ',
      'can you ',
      'could you ',
      'i need to ',
      'i should ',
      'i have to ',
      'i want to ',
      'i need ',
      'need to ',
      'have to ',
      'make sure to ',
      'remember to ',
      'for me ',
      'for me to ',
    ];

    bool changed = true;

    while (changed) {
      changed = false;

      for (final filler in fillers) {
        if (text.startsWith(filler)) {
          text = text.substring(filler.length).trim();
          changed = true;
        }
      }
    }

    return text;
  }

  int _extractRepeatCount(String input) {
    final lower = input.toLowerCase();

    final digitMatch = RegExp(r'(\d+)\s*(times|x)\b').firstMatch(lower);
    if (digitMatch != null) {
      return int.tryParse(digitMatch.group(1) ?? '') ?? 1;
    }

    if (lower.contains('once')) return 1;
    if (lower.contains('twice')) return 2;
    if (lower.contains('three times')) return 3;
    if (lower.contains('four times')) return 4;
    if (lower.contains('five times')) return 5;

    return 1;
  }

  int? _extractExplicitDuration(String input) {
    final lower = input.toLowerCase();

    final hourMatch = RegExp(r'(\d+)\s*(hour|hr|hrs)\b').firstMatch(lower);
    if (hourMatch != null) {
      final hours = int.tryParse(hourMatch.group(1) ?? '');
      if (hours != null) return hours * 60;
    }

    final anHourMatch = RegExp(r'\ban?\s+hour\b').firstMatch(lower);
    if (anHourMatch != null) {
      return 60;
    }

    final minMatch =
        RegExp(r'(\d+)\s*(min|mins|minute|minutes)\b').firstMatch(lower);
    if (minMatch != null) {
      return int.tryParse(minMatch.group(1) ?? '');
    }

    return null;
  }

  DateTime? _extractRelativeDate(String input) {
    final lower = input.toLowerCase();
    final today = AppDateUtils.dateOnly(DateTime.now());

    if (RegExp(r'\btoday\b').hasMatch(lower)) {
      return today;
    }

    if (RegExp(r'\btomorrow\b').hasMatch(lower)) {
      return today.add(const Duration(days: 1));
    }

    final nextWeekdayMatch = RegExp(
      r'\bnext\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
    ).firstMatch(lower);

    if (nextWeekdayMatch != null) {
      final weekday = _weekdayFromName(nextWeekdayMatch.group(1)!);
      if (weekday != null) {
        return _nextWeekdayAfterThisWeek(weekday, today);
      }
    }

    return null;
  }

  _WeekBucket? _extractWeekBucket(String input) {
    final lower = input.toLowerCase();

    if (lower.contains('week after next') ||
        lower.contains('next to next week') ||
        lower.contains('two weeks from now')) {
      return _WeekBucket.weekAfterNext;
    }

    if (lower.contains('next week')) {
      return _WeekBucket.nextWeek;
    }

    if (lower.contains('this week')) {
      return _WeekBucket.thisWeek;
    }

    return null;
  }

  DateTime _nextWeekdayAfterThisWeek(int weekday, DateTime today) {
    final normalizedToday = AppDateUtils.dateOnly(today);
    final thisWeekStart =
        normalizedToday.subtract(Duration(days: normalizedToday.weekday - 1));
    final nextWeekStart = thisWeekStart.add(const Duration(days: 7));
    return nextWeekStart.add(Duration(days: weekday - 1));
  }

  _RecurringPattern? _extractRecurringPattern(String input) {
    final lower = input.toLowerCase();

    if (!lower.contains('every')) {
      return null;
    }

    final isBiweekly = RegExp(r'\bevery other\b').hasMatch(lower) ||
        RegExp(r'\bevery other week\b').hasMatch(lower) ||
        RegExp(r'\bevery 2 weeks\b').hasMatch(lower);

    final intervalWeeks = isBiweekly ? 2 : 1;

    if (RegExp(r'\bevery\s+day\b').hasMatch(lower) ||
        RegExp(r'\beach\s+day\b').hasMatch(lower)) {
      return _RecurringPattern(
        weekdays: const [1, 2, 3, 4, 5, 6, 7],
        intervalWeeks: intervalWeeks,
      );
    }

    if (RegExp(r'\bevery\s+weekday\b').hasMatch(lower)) {
      return _RecurringPattern(
        weekdays: const [1, 2, 3, 4, 5],
        intervalWeeks: intervalWeeks,
      );
    }

    if (RegExp(r'\bevery\s+weekend\b').hasMatch(lower)) {
      return _RecurringPattern(
        weekdays: const [6, 7],
        intervalWeeks: intervalWeeks,
      );
    }

    final found = <int>{};
    final matches = RegExp(
      r'\b(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
    ).allMatches(lower);

    for (final match in matches) {
      final weekday = _weekdayFromName(match.group(1)!);
      if (weekday != null) {
        found.add(weekday);
      }
    }

    if (found.isEmpty) {
      return null;
    }

    final weekdays = found.toList()..sort();
    return _RecurringPattern(
      weekdays: weekdays,
      intervalWeeks: intervalWeeks,
    );
  }

  List<DateTime> _expandRecurringPattern(_RecurringPattern pattern) {
    final today = AppDateUtils.dateOnly(DateTime.now());
    final dates = <DateTime>[];

    for (final weekday in pattern.weekdays) {
      final first = AppDateUtils.nextWeekday(weekday);

      for (int week = 0;
          week < recurringWeeksToGenerate;
          week += pattern.intervalWeeks) {
        final candidate = first.add(Duration(days: 7 * week));
        if (!candidate.isBefore(today)) {
          dates.add(candidate);
        }
      }
    }

    dates.sort();
    return dates;
  }

  _ParsedTimeRange? _extractTimeRange(String input) {
    final lower = input.toLowerCase();

    final match = RegExp(
      r'(\d{1,2})(?::(\d{2}))?\s*(am|pm)?\s*(?:-|to)\s*(\d{1,2})(?::(\d{2}))?\s*(am|pm)?',
    ).firstMatch(lower);

    if (match == null) return null;

    int startHour = int.parse(match.group(1)!);
    final startMinute = int.tryParse(match.group(2) ?? '') ?? 0;
    final startPeriod = match.group(3);

    int endHour = int.parse(match.group(4)!);
    final endMinute = int.tryParse(match.group(5) ?? '') ?? 0;
    final endPeriod = match.group(6);

    startHour = _convertHour(startHour, startPeriod);
    endHour = _convertHour(endHour, endPeriod);

    if (startPeriod == null && endPeriod != null) {
      startHour = _alignMissingPeriod(startHour, endHour);
    } else if (startPeriod != null && endPeriod == null) {
      endHour = _alignMissingPeriod(endHour, startHour);
    } else if (startPeriod == null &&
        endPeriod == null &&
        endHour <= startHour) {
      endHour += 12;
    }

    return _ParsedTimeRange(
      startHour: startHour,
      startMinute: startMinute,
      endHour: endHour,
      endMinute: endMinute,
    );
  }

  _ParsedSingleTime? _extractSingleTime(String input) {
    final lower = input.toLowerCase();

    final match = RegExp(
      r'(?:^|\s)(?:at\s+)?(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b',
    ).firstMatch(lower);

    if (match != null) {
      var hour = int.parse(match.group(1)!);
      final minute = int.tryParse(match.group(2) ?? '') ?? 0;
      final period = match.group(3)!;

      hour = _convertHour(hour, period);

      return _ParsedSingleTime(
        hour: hour,
        minute: minute,
      );
    }

    final simpleMatch = RegExp(
      r'(?:^|\s)(?:at\s+)?(\d{1,2})\b',
    ).firstMatch(lower);

    if (simpleMatch != null) {
      final rawHour = int.parse(simpleMatch.group(1)!);

      final looksLikeDate = RegExp(r'\b\d{1,2}\/\d{1,2}\b').hasMatch(lower) ||
          RegExp(r'\b\d{1,2}(st|nd|rd|th)\b').hasMatch(lower);

      if (looksLikeDate) {
        return null;
      }

      if (rawHour >= 1 && rawHour <= 8) {
        return _ParsedSingleTime(hour: rawHour + 12, minute: 0);
      }

      if (rawHour >= 9 && rawHour <= 11) {
        return _ParsedSingleTime(hour: rawHour, minute: 0);
      }
    }

    return null;
  }

  _ParsedSingleTime? _extractDeadlineTime(String input) {
    final lower = input.toLowerCase();

    final match = RegExp(
      r'\b(by|before|until)\s+(\d{1,2})(?::(\d{2}))?\s*(am|pm)?\b',
    ).firstMatch(lower);

    if (match == null) return null;

    var hour = int.parse(match.group(2)!);
    final minute = int.tryParse(match.group(3) ?? '') ?? 0;
    final period = match.group(4);

    hour = _convertHour(hour, period);

    if (period == null) {
      if (hour >= 1 && hour <= 8) {
        hour += 12;
      }
    }

    return _ParsedSingleTime(
      hour: hour,
      minute: minute,
    );
  }

  int _convertHour(int hour, String? period) {
    if (period == 'am') {
      return hour == 12 ? 0 : hour;
    }
    if (period == 'pm') {
      return hour == 12 ? 12 : hour + 12;
    }
    return hour;
  }

  int _alignMissingPeriod(int hour, int referenceHour) {
    if (hour > 12) return hour;
    if (referenceHour >= 12 && hour < 12) return hour + 12;
    return hour;
  }

  DateTime? _extractExplicitDate(String input) {
    final lower = input.toLowerCase();
    final today = AppDateUtils.dateOnly(DateTime.now());

    final monthNamePattern =
        r'(january|jan|february|feb|march|mar|april|apr|may|june|jun|july|jul|august|aug|september|sep|october|oct|november|nov|december|dec)';

    final dayMonthMatch = RegExp(
      r'(\d{1,2})(st|nd|rd|th)?\s+' + monthNamePattern,
    ).firstMatch(lower);

    if (dayMonthMatch != null) {
      final day = int.tryParse(dayMonthMatch.group(1) ?? '');
      final month = _monthFromName(dayMonthMatch.group(3) ?? '');
      if (day != null && month != null) {
        return _resolveFutureDate(day: day, month: month, today: today);
      }
    }

    final monthDayMatch = RegExp(
      monthNamePattern + r'\s+(\d{1,2})(st|nd|rd|th)?',
    ).firstMatch(lower);

    if (monthDayMatch != null) {
      final month = _monthFromName(monthDayMatch.group(1) ?? '');
      final day = int.tryParse(monthDayMatch.group(2) ?? '');
      if (day != null && month != null) {
        return _resolveFutureDate(day: day, month: month, today: today);
      }
    }

    final slashWithYearMatch =
        RegExp(r'\b(\d{1,2})\/(\d{1,2})\/(\d{4})\b').firstMatch(lower);
    if (slashWithYearMatch != null) {
      final first = int.tryParse(slashWithYearMatch.group(1) ?? '');
      final second = int.tryParse(slashWithYearMatch.group(2) ?? '');
      final year = int.tryParse(slashWithYearMatch.group(3) ?? '');

      if (first != null && second != null && year != null) {
        if (_isValidDate(year, first, second)) {
          return AppDateUtils.dateOnly(DateTime(year, first, second));
        }
      }
    }

    final slashMatch = RegExp(r'\b(\d{1,2})\/(\d{1,2})\b').firstMatch(lower);
    if (slashMatch != null) {
      final first = int.tryParse(slashMatch.group(1) ?? '');
      final second = int.tryParse(slashMatch.group(2) ?? '');

      if (first != null && second != null) {
        return _resolveFutureDate(day: second, month: first, today: today);
      }
    }

    return null;
  }

  int? _extractWeekday(String input) {
    final lower = input.toLowerCase();

    if (lower.contains('monday')) return 1;
    if (lower.contains('tuesday')) return 2;
    if (lower.contains('wednesday')) return 3;
    if (lower.contains('thursday')) return 4;
    if (lower.contains('friday')) return 5;
    if (lower.contains('saturday')) return 6;
    if (lower.contains('sunday')) return 7;

    return null;
  }

  List<int> _extractWeekdayGroup(String input) {
    final lower = input.toLowerCase();
    final found = <int>{};

    final rangeMatch = RegExp(
      r'(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\s*-\s*(monday|tuesday|wednesday|thursday|friday|saturday|sunday)',
    ).firstMatch(lower);

    if (rangeMatch != null) {
      final start = _weekdayFromName(rangeMatch.group(1)!);
      final end = _weekdayFromName(rangeMatch.group(2)!);

      if (start != null && end != null) {
        if (start <= end) {
          for (int day = start; day <= end; day++) {
            found.add(day);
          }
        } else {
          for (int day = start; day <= 7; day++) {
            found.add(day);
          }
          for (int day = 1; day <= end; day++) {
            found.add(day);
          }
        }
      }
    }

    final matches = RegExp(
      r'\b(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
    ).allMatches(lower);

    for (final match in matches) {
      final weekday = _weekdayFromName(match.group(1)!);
      if (weekday != null) {
        found.add(weekday);
      }
    }

    final result = found.toList()..sort();
    return result;
  }

  int? _weekdayFromName(String value) {
    switch (value.toLowerCase()) {
      case 'monday':
        return 1;
      case 'tuesday':
        return 2;
      case 'wednesday':
        return 3;
      case 'thursday':
        return 4;
      case 'friday':
        return 5;
      case 'saturday':
        return 6;
      case 'sunday':
        return 7;
      default:
        return null;
    }
  }

  String _cleanTaskTitle(String input) {
    var text = input.toLowerCase();

    text = text.replaceAll(
      RegExp(
        r'\b(hi|hello|hey|yo|please|can you|could you|i need to|i should|i have to|i want to|need to|have to|make sure to|remember to|then)\b',
      ),
      '',
    );

    text = text.replaceAll(
      RegExp(
        r'\bnext\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
      ),
      '',
    );

    text = text.replaceAll(
      RegExp(
        r'\b(today|tomorrow|this week|next week|week after next|next to next week)\b',
      ),
      '',
    );
    text = text.replaceAll(RegExp(r'\bevery other week\b'), '');
    text = text.replaceAll(RegExp(r'\bevery other\b'), '');
    text = text.replaceAll(RegExp(r'\bevery 2 weeks\b'), '');
    text = text.replaceAll(RegExp(r'\bevery\s+(day|weekday|weekend)\b'), '');

    text = text.replaceAll(
      RegExp(
        r'\b(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
      ),
      '',
    );

    text = text.replaceAll(
      RegExp(
        r'\b\d{1,2}(?::\d{2})?\s*(am|pm)?\s*(?:-|to)\s*\d{1,2}(?::\d{2})?\s*(am|pm)?\b',
      ),
      '',
    );

    text = text.replaceAll(
      RegExp(r'\b(by|before|until)\s+\d{1,2}(?::\d{2})?\s*(am|pm)?\b'),
      '',
    );

    text = text.replaceAll(
      RegExp(r'(?:^|\s)(?:at\s+)?\d{1,2}(?::\d{2})?\s*(am|pm)\b'),
      '',
    );

    text = text.replaceAll(
      RegExp(
        r'\b(january|jan|february|feb|march|mar|april|apr|may|june|jun|july|jul|august|aug|september|sep|october|oct|november|nov|december|dec)\s+\d{1,2}(st|nd|rd|th)?\b',
      ),
      '',
    );

    text = text.replaceAll(
      RegExp(
        r'\b\d{1,2}(st|nd|rd|th)?\s+(january|jan|february|feb|march|mar|april|apr|may|june|jun|july|jul|august|aug|september|sep|october|oct|november|nov|december|dec)\b',
      ),
      '',
    );

    text = text.replaceAll(RegExp(r'\b\d{1,2}\/\d{1,2}(\/\d{4})?\b'), '');
    text = text.replaceAll(RegExp(r'\b\d+\s*(times|x)\b'), '');
    text = text.replaceAll(RegExp(r'\bonce\b'), '');
    text = text.replaceAll(RegExp(r'\btwice\b'), '');
    text = text.replaceAll(RegExp(r'\bthree times\b'), '');
    text = text.replaceAll(RegExp(r'\bfour times\b'), '');
    text = text.replaceAll(RegExp(r'\bfive times\b'), '');
    text = text.replaceAll(RegExp(r'\b\d+\s*(hours?|hrs?)\b'), '');
    text = text.replaceAll(RegExp(r'\ban?\s+hour\b'), '');
    text = text.replaceAll(RegExp(r'\b\d+\s*(mins?|minutes?)\b'), '');

    text = text.replaceAll(RegExp(r'\baround\b'), '');
    text = text.replaceAll(
      RegExp(r'(^|\s)(on|at|by|for|to|from|and|every|week|before|until)(\s|$)'),
      ' ',
    );

    text = text.replaceAll(RegExp(r'[.,:;]+'), ' ');
    text = text.replaceAll(RegExp(r'^[\s\-_,.]+'), '');
    text = text.replaceAll(RegExp(r'[\s\-_,.]+$'), '');
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();

    return text;
  }

  (DateTime, DateTime)? _inferAutomaticTimeSlot({
    required String title,
    required DateTime date,
    required int durationMinutes,
  }) {
    final lower = title.toLowerCase();

    int startHour = 17;
    int startMinute = 0;

    if (lower.contains('workout') ||
        lower.contains('gym') ||
        lower.contains('exercise') ||
        lower.contains('run')) {
      startHour = 18;
      startMinute = 0;
    } else if (lower.contains('study') ||
        lower.contains('review') ||
        lower.contains('read') ||
        lower.contains('assignment') ||
        lower.contains('project')) {
      startHour = 16;
      startMinute = 0;
    } else if (lower.contains('class')) {
      startHour = 10;
      startMinute = 0;
    } else if (lower.contains('work')) {
      startHour = 11;
      startMinute = 0;
    } else if (lower.contains('call') ||
        lower.contains('meeting') ||
        lower.contains('email')) {
      startHour = 14;
      startMinute = 0;
    }

    final start = DateTime(
      date.year,
      date.month,
      date.day,
      startHour,
      startMinute,
    );
    final end = start.add(Duration(minutes: durationMinutes));

    return (start, end);
  }

  int _estimateDuration(String input) {
    final lower = input.toLowerCase();

    if (lower.contains('workout') ||
        lower.contains('exercise') ||
        lower.contains('gym')) {
      return 60;
    }

    if (lower.contains('study') ||
        lower.contains('review') ||
        lower.contains('read')) {
      return 60;
    }

    if (lower.contains('call') ||
        lower.contains('email') ||
        lower.contains('reply')) {
      return 15;
    }

    if (lower.contains('project') ||
        lower.contains('assignment') ||
        lower.contains('proposal') ||
        lower.contains('draft') ||
        lower.contains('work') ||
        lower.contains('paycheck')) {
      return 60;
    }

    return 30;
  }

  bool _isHeavyTask(String input, int duration) {
    final lower = input.toLowerCase();

    if (duration >= 60) {
      return true;
    }

    if (lower.contains('project') ||
        lower.contains('assignment') ||
        lower.contains('proposal') ||
        lower.contains('draft') ||
        lower.contains('deep work') ||
        lower.contains('work') ||
        lower.contains('study')) {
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
        lower.contains('proposal')) {
      return 1;
    }

    if (lower.contains('birthday') ||
        lower.contains('interview') ||
        lower.contains('appointment') ||
        lower.contains('paycheck')) {
      return 1;
    }

    if (isHeavy) {
      return 2;
    }

    return 3;
  }

  int? _monthFromName(String monthName) {
    switch (monthName.toLowerCase()) {
      case 'january':
      case 'jan':
        return 1;
      case 'february':
      case 'feb':
        return 2;
      case 'march':
      case 'mar':
        return 3;
      case 'april':
      case 'apr':
        return 4;
      case 'may':
        return 5;
      case 'june':
      case 'jun':
        return 6;
      case 'july':
      case 'jul':
        return 7;
      case 'august':
      case 'aug':
        return 8;
      case 'september':
      case 'sep':
        return 9;
      case 'october':
      case 'oct':
        return 10;
      case 'november':
      case 'nov':
        return 11;
      case 'december':
      case 'dec':
        return 12;
      default:
        return null;
    }
  }

  DateTime? _resolveFutureDate({
    required int day,
    required int month,
    required DateTime today,
  }) {
    var year = today.year;

    if (!_isValidDate(year, month, day)) {
      return null;
    }

    var candidate = AppDateUtils.dateOnly(DateTime(year, month, day));

    if (candidate.isBefore(today)) {
      year += 1;
      if (!_isValidDate(year, month, day)) {
        return null;
      }
      candidate = AppDateUtils.dateOnly(DateTime(year, month, day));
    }

    return candidate;
  }

  bool _isValidDate(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > 31) {
      return false;
    }

    try {
      final date = DateTime(year, month, day);
      return date.year == year && date.month == month && date.day == day;
    } catch (_) {
      return false;
    }
  }

  String _capitalize(String text) {
    if (text.isEmpty) {
      return text;
    }
    return text[0].toUpperCase() + text.substring(1);
  }
}

class _ParsedDraft {
  final String title;
  final int duration;
  final bool isHeavy;
  final DateTime? date;
  final DateTime? startTime;
  final DateTime? endTime;
  final int priority;

  const _ParsedDraft({
    required this.title,
    required this.duration,
    required this.isHeavy,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.priority,
  });
}

class _ParsedTimeRange {
  final int startHour;
  final int startMinute;
  final int endHour;
  final int endMinute;

  const _ParsedTimeRange({
    required this.startHour,
    required this.startMinute,
    required this.endHour,
    required this.endMinute,
  });
}

class _ParsedSingleTime {
  final int hour;
  final int minute;

  const _ParsedSingleTime({
    required this.hour,
    required this.minute,
  });
}

class _RecurringPattern {
  final List<int> weekdays;
  final int intervalWeeks;

  const _RecurringPattern({
    required this.weekdays,
    required this.intervalWeeks,
  });
}

enum _WeekBucket {
  thisWeek,
  nextWeek,
  weekAfterNext,
}