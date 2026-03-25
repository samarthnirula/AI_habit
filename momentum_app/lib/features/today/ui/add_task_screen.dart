import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:momentum_app/core/utils/app_date_utils.dart';
import 'package:momentum_app/features/today/state/today_providers.dart';

class AddTaskScreen extends ConsumerStatefulWidget {
  final String? taskId;
  final String? initialTitle;
  final int? initialDuration;
  final DateTime? initialDate;
  final DateTime? initialStartTime;
  final DateTime? initialEndTime;

  const AddTaskScreen({
    super.key,
    this.taskId,
    this.initialTitle,
    this.initialDuration,
    this.initialDate,
    this.initialStartTime,
    this.initialEndTime,
  });

  @override
  ConsumerState<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends ConsumerState<AddTaskScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _durationController;

  DateTime? _selectedDate;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;

  bool get _isEditing => widget.taskId != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle ?? '');
    _durationController = TextEditingController(
      text: (widget.initialDuration ?? 30).toString(),
    );
    _selectedDate = widget.initialDate == null
        ? null
        : AppDateUtils.dateOnly(widget.initialDate!);

    _startTime = widget.initialStartTime == null
        ? null
        : TimeOfDay(
            hour: widget.initialStartTime!.hour,
            minute: widget.initialStartTime!.minute,
          );

    _endTime = widget.initialEndTime == null
        ? null
        : TimeOfDay(
            hour: widget.initialEndTime!.hour,
            minute: widget.initialEndTime!.minute,
          );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );

    if (picked == null) return;

    setState(() {
      _selectedDate = AppDateUtils.dateOnly(picked);
    });
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime ?? const TimeOfDay(hour: 9, minute: 0),
    );

    if (picked == null) return;

    setState(() {
      _startTime = picked;
    });
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime ??
          _startTime ??
          const TimeOfDay(hour: 10, minute: 0),
    );

    if (picked == null) return;

    setState(() {
      _endTime = picked;
    });
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hour12 = time.hour == 0
        ? 12
        : time.hour > 12
            ? time.hour - 12
            : time.hour;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';
    return '$hour12:$minute $period';
  }

  DateTime? _combine(DateTime? date, TimeOfDay? time) {
    if (date == null || time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  bool get _hasTimedRange => _selectedDate != null && _startTime != null && _endTime != null;

  int _resolvedDuration() {
    final typed = int.tryParse(_durationController.text.trim());
    if (_hasTimedRange) {
      final start = _combine(_selectedDate, _startTime)!;
      var end = _combine(_selectedDate, _endTime)!;
      if (!end.isAfter(start)) {
        end = end.add(const Duration(hours: 12));
      }
      return end.difference(start).inMinutes;
    }
    return typed ?? 30;
  }

  bool _hasTimeRangeError() {
    if (_selectedDate == null) return false;
    if (_startTime == null || _endTime == null) return false;

    final start = _combine(_selectedDate, _startTime)!;
    final end = _combine(_selectedDate, _endTime)!;
    return start.isAtSameMomentAs(end);
  }

  bool _hasOverlap() {
    if (_selectedDate == null || _startTime == null) return false;

    final duration = _resolvedDuration();
    final start = _combine(_selectedDate, _startTime)!;
    DateTime? end;

    if (_endTime != null) {
      end = _combine(_selectedDate, _endTime)!;
      if (!end.isAfter(start)) {
        end = end.add(const Duration(hours: 12));
      }
    } else {
      end = start.add(Duration(minutes: duration));
    }

    return ref.watch(todayTasksProvider.notifier).wouldOverlapTimedTask(
          date: _selectedDate!,
          startTime: start,
          endTime: end,
          excludingTaskId: widget.taskId,
        );
  }

  Future<void> _saveTask() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    if (_hasTimeRangeError()) {
      await showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Invalid time range'),
            content: const Text('Start and end time cannot be the same.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
      return;
    }

    if (_hasOverlap()) {
      await showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: const Text('Time conflict'),
            content: const Text(
              'This time overlaps with another task on that day.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );
      return;
    }

    final duration = _resolvedDuration();
    final isHeavy = duration >= 60;
    final notifier = ref.read(todayTasksProvider.notifier);

    if (_selectedDate != null) {
      final wouldExceed = notifier.wouldExceedDateLimit(
        date: _selectedDate!,
        duration: duration,
        isHeavy: isHeavy,
        excludingTaskId: widget.taskId,
      );

      if (wouldExceed) {
        await showDialog<void>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text('Cannot save task'),
              content: const Text(
                'This date already exceeds your planner limits. Pick another date or reduce the duration.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
        return;
      }
    }

    final startDateTime = _combine(_selectedDate, _startTime);
    DateTime? endDateTime = _combine(_selectedDate, _endTime);

    if (startDateTime != null && endDateTime != null && !endDateTime.isAfter(startDateTime)) {
      endDateTime = endDateTime.add(const Duration(hours: 12));
    }

    if (_isEditing) {
      await notifier.editTask(
        taskId: widget.taskId!,
        title: title,
        duration: duration,
        date: _selectedDate,
        startTime: startDateTime,
        endTime: endDateTime,
      );
    } else {
      await notifier.addTask(
        title: title,
        duration: duration,
        date: _selectedDate,
        startTime: startDateTime,
        endTime: endDateTime,
      );
    }

    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final duration = _resolvedDuration();
    final isHeavy = duration >= 60;

    final wouldExceed = _selectedDate == null
        ? false
        : ref.watch(todayTasksProvider.notifier).wouldExceedDateLimit(
              date: _selectedDate!,
              duration: duration,
              isHeavy: isHeavy,
              excludingTaskId: widget.taskId,
            );

    final hasOverlap = _hasOverlap();
    final hasTimeError = _hasTimeRangeError();

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Task' : 'Add Task'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: ListView(
          children: [
            TextField(
              controller: _titleController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Task title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _durationController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: _hasTimedRange
                    ? 'Duration (auto from time range)'
                    : 'Duration (minutes)',
                border: const OutlineInputBorder(),
                enabled: !_hasTimedRange,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('When'),
              subtitle: Text(
                _selectedDate == null
                    ? 'Inbox'
                    : AppDateUtils.shortDateLabel(_selectedDate),
              ),
              trailing: Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedDate = null;
                        _startTime = null;
                        _endTime = null;
                      });
                    },
                    child: const Text('Inbox'),
                  ),
                  OutlinedButton(
                    onPressed: _pickDate,
                    child: const Text('Pick Date'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Start time'),
              subtitle: Text(
                _startTime == null ? 'Not set' : _formatTimeOfDay(_startTime!),
              ),
              trailing: OutlinedButton(
                onPressed: _selectedDate == null ? null : _pickStartTime,
                child: const Text('Pick'),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('End time'),
              subtitle: Text(
                _endTime == null ? 'Not set' : _formatTimeOfDay(_endTime!),
              ),
              trailing: Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: _selectedDate == null
                        ? null
                        : () {
                            setState(() {
                              _endTime = null;
                            });
                          },
                    child: const Text('Clear'),
                  ),
                  OutlinedButton(
                    onPressed: _selectedDate == null ? null : _pickEndTime,
                    child: const Text('Pick'),
                  ),
                ],
              ),
            ),
            if (_selectedDate == null) ...[
              const SizedBox(height: 8),
              const Text(
                'Pick a date to enable time selection.',
                style: TextStyle(color: Colors.white60),
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Resolved duration: $duration min',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (hasTimeError) ...[
              const SizedBox(height: 12),
              const Text(
                'Start and end time cannot be the same.',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (hasOverlap) ...[
              const SizedBox(height: 12),
              const Text(
                'This time overlaps with another task.',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (wouldExceed) ...[
              const SizedBox(height: 12),
              const Text(
                'This date is over your planner limit.',
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _saveTask,
                child: Text(_isEditing ? 'Save Changes' : 'Save Task'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}