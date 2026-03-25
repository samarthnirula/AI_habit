import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:momentum_app/core/utils/app_date_utils.dart';
import 'package:momentum_app/features/today/state/today_providers.dart';

class TaskFormScreen extends ConsumerStatefulWidget {
  const TaskFormScreen({
    super.key,
    this.taskId,
    this.initialTitle,
    this.initialDuration,
    this.initialDate,
    this.initialStartTime,
    this.initialEndTime,
  });

  final String? taskId;
  final String? initialTitle;
  final int? initialDuration;
  final DateTime? initialDate;
  final DateTime? initialStartTime;
  final DateTime? initialEndTime;

  @override
  ConsumerState<TaskFormScreen> createState() => _TaskFormScreenState();
}

class _TaskFormScreenState extends ConsumerState<TaskFormScreen> {
  late final TextEditingController _titleController;
  late final TextEditingController _durationController;

  DateTime? _selectedDate;
  TimeOfDay? _selectedStartTime;
  TimeOfDay? _selectedEndTime;
  bool _saving = false;

  bool get _isEditing => widget.taskId != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle ?? '');
    _durationController = TextEditingController(
      text: (widget.initialDuration ?? 30).toString(),
    );
    _selectedDate = widget.initialDate;
    _selectedStartTime = widget.initialStartTime == null
        ? null
        : TimeOfDay.fromDateTime(widget.initialStartTime!);
    _selectedEndTime = widget.initialEndTime == null
        ? null
        : TimeOfDay.fromDateTime(widget.initialEndTime!);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime? value) {
    if (value == null) return 'No date';
    return '${value.month}/${value.day}/${value.year}';
  }

  String _formatTime(TimeOfDay? value) {
    if (value == null) return 'Not set';
    final hour = value.hourOfPeriod == 0 ? 12 : value.hourOfPeriod;
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = value.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $suffix';
  }

  DateTime? _combine(DateTime? date, TimeOfDay? time) {
    if (date == null || time == null) return null;
    return DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 730)),
    );

    if (picked == null) return;

    setState(() {
      _selectedDate = AppDateUtils.dateOnly(picked);
    });
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedStartTime ?? const TimeOfDay(hour: 9, minute: 0),
    );

    if (picked == null) return;

    setState(() {
      _selectedStartTime = picked;
    });
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedEndTime ?? const TimeOfDay(hour: 10, minute: 0),
    );

    if (picked == null) return;

    setState(() {
      _selectedEndTime = picked;
    });
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final duration = int.tryParse(_durationController.text.trim()) ?? 30;

    if (title.isEmpty || duration <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a title and valid duration.')),
      );
      return;
    }

    setState(() {
      _saving = true;
    });

    final startTime = _combine(_selectedDate, _selectedStartTime);
    final endTime = _combine(_selectedDate, _selectedEndTime);

    if (_isEditing) {
      await ref.read(todayTasksProvider.notifier).editTask(
            taskId: widget.taskId!,
            title: title,
            duration: duration,
            date: _selectedDate,
            startTime: startTime,
            endTime: endTime,
          );
    } else {
      await ref.read(todayTasksProvider.notifier).addTask(
            title: title,
            duration: duration,
            date: _selectedDate,
            startTime: startTime,
            endTime: endTime,
          );
    }

    if (!mounted) return;
    context.go('/today');
  }

  InputDecoration _fieldDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.05),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(
          color: Color(0xFF8E7CFF),
          width: 1.4,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101321),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          _isEditing ? 'Edit Task' : 'New Task',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF6C63FF),
                  Color(0xFF8E7CFF),
                ],
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.24),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Text(
              _isEditing
                  ? 'Update the details and keep your schedule clean.'
                  : 'Create a task that fits cleanly into your day.',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Title',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _titleController,
            decoration: _fieldDecoration('Study biology, workout, call professor...'),
          ),
          const SizedBox(height: 18),
          const Text(
            'Duration (minutes)',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _durationController,
            keyboardType: TextInputType.number,
            decoration: _fieldDecoration('30'),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
            child: Column(
              children: [
                _PickerRow(
                  title: 'Date',
                  value: _formatDate(_selectedDate),
                  onTap: _pickDate,
                  icon: Icons.calendar_month,
                ),
                const SizedBox(height: 12),
                _PickerRow(
                  title: 'Start time',
                  value: _formatTime(_selectedStartTime),
                  onTap: _pickStartTime,
                  icon: Icons.schedule,
                ),
                const SizedBox(height: 12),
                _PickerRow(
                  title: 'End time',
                  value: _formatTime(_selectedEndTime),
                  onTap: _pickEndTime,
                  icon: Icons.timer_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  onPressed: () => context.go('/today'),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                    backgroundColor: const Color(0xFF6C63FF),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Saving...' : (_isEditing ? 'Save changes' : 'Create task')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.title,
    required this.value,
    required this.onTap,
    required this.icon,
  });

  final String title;
  final String value;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Icon(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              value,
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}