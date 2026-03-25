import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:momentum_app/data/models/user_preferences.dart';
import 'package:momentum_app/features/personalization/state/personalization_onboarding_provider.dart';
import 'package:momentum_app/features/personalization/state/user_preferences_provider.dart';

class PersonalizationScreen extends ConsumerStatefulWidget {
  const PersonalizationScreen({super.key});

  @override
  ConsumerState<PersonalizationScreen> createState() =>
      _PersonalizationScreenState();
}

class _PersonalizationScreenState
    extends ConsumerState<PersonalizationScreen> {
  late String _primaryFocus;
  late double _hoursPerDay;
  late bool _heavyTasksFirst;
  late bool _lighterWeekends;
  late TimeOfDay _sleepTime;
  late TimeOfDay _wakeTime;
  late double _sleepBufferMinutes;
  late double _transitionMinutes;

  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_initialized) return;

    final prefs = ref.read(userPreferencesProvider);
    _primaryFocus = prefs.primaryFocus;
    _hoursPerDay = prefs.preferredHoursPerDay.toDouble();
    _heavyTasksFirst = prefs.heavyTasksFirst;
    _lighterWeekends = prefs.lighterWeekends;
    _sleepTime =
        TimeOfDay(hour: prefs.idealSleepHour, minute: prefs.idealSleepMinute);
    _wakeTime =
        TimeOfDay(hour: prefs.idealWakeHour, minute: prefs.idealWakeMinute);
    _sleepBufferMinutes = prefs.sleepProtectionBufferMinutes.toDouble();
    _transitionMinutes = prefs.taskTransitionMinutes.toDouble();
    _initialized = true;
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final suffix = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $suffix';
  }

  Future<void> _pickSleepTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _sleepTime,
    );
    if (picked == null) return;
    setState(() {
      _sleepTime = picked;
    });
  }

  Future<void> _pickWakeTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _wakeTime,
    );
    if (picked == null) return;
    setState(() {
      _wakeTime = picked;
    });
  }

  Future<void> _save() async {
    final notifier = ref.read(userPreferencesProvider.notifier);

    await notifier.updateAll(
      UserPreferences(
        primaryFocus: _primaryFocus,
        preferredHoursPerDay: _hoursPerDay.round(),
        heavyTasksFirst: _heavyTasksFirst,
        lighterWeekends: _lighterWeekends,
        idealSleepHour: _sleepTime.hour,
        idealSleepMinute: _sleepTime.minute,
        idealWakeHour: _wakeTime.hour,
        idealWakeMinute: _wakeTime.minute,
        sleepProtectionBufferMinutes: _sleepBufferMinutes.round(),
        taskTransitionMinutes: _transitionMinutes.round(),
      ),
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Preferences saved')),
    );
  }

  Widget _focusChip(String value, String label) {
    final selected = _primaryFocus == value;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() {
          _primaryFocus = value;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final savedPrefs = ref.watch(userPreferencesProvider);
    final onboardingDone = ref.watch(personalizationOnboardingProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF101321),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Personalization',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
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
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Make planning feel like it fits you',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'These preferences shape how Momentum plans your day, protects your energy, and spreads work realistically.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    onboardingDone
                        ? 'Setup completed'
                        : 'Setup not completed yet',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => context.push('/personalization-onboarding'),
                  child: Text(onboardingDone ? 'Redo setup' : 'Start setup'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _SectionCard(
            title: 'Main focus',
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _focusChip('study', 'Study'),
                _focusChip('workout', 'Workout'),
                _focusChip('work', 'Work'),
                _focusChip('balanced', 'Balanced'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Preferred hours per day: ${_hoursPerDay.round()}',
            child: Slider(
              value: _hoursPerDay,
              min: 1,
              max: 10,
              divisions: 9,
              label: _hoursPerDay.round().toString(),
              onChanged: (value) {
                setState(() {
                  _hoursPerDay = value;
                });
              },
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Planning style',
            child: Column(
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Put heavy tasks first'),
                  subtitle: const Text(
                    'Useful if you want difficult work earlier in the day or week.',
                  ),
                  value: _heavyTasksFirst,
                  onChanged: (value) {
                    setState(() {
                      _heavyTasksFirst = value;
                    });
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Keep weekends lighter'),
                  subtitle: const Text(
                    'Useful if you want the planner to avoid loading weekends too much.',
                  ),
                  value: _lighterWeekends,
                  onChanged: (value) {
                    setState(() {
                      _lighterWeekends = value;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _SectionCard(
            title: 'Sleep + recovery',
            child: Column(
              children: [
                _PrefRow(
                  title: 'Ideal sleep time',
                  value: _formatTime(_sleepTime),
                  onTap: _pickSleepTime,
                ),
                const SizedBox(height: 12),
                _PrefRow(
                  title: 'Ideal wake time',
                  value: _formatTime(_wakeTime),
                  onTap: _pickWakeTime,
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Protected wind-down / wake-up buffer: ${_sleepBufferMinutes.round()} min',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Slider(
                  value: _sleepBufferMinutes,
                  min: 0,
                  max: 120,
                  divisions: 8,
                  label: '${_sleepBufferMinutes.round()}',
                  onChanged: (value) {
                    setState(() {
                      _sleepBufferMinutes = value;
                    });
                  },
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Task transition time: ${_transitionMinutes.round()} min',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Slider(
                  value: _transitionMinutes,
                  min: 0,
                  max: 45,
                  divisions: 9,
                  label: '${_transitionMinutes.round()}',
                  onChanged: (value) {
                    setState(() {
                      _transitionMinutes = value;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.08),
                  Colors.white.withValues(alpha: 0.04),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Currently saved',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _SavedPill(label: 'Focus: ${savedPrefs.primaryFocus}'),
                    _SavedPill(label: 'Hours/day: ${savedPrefs.preferredHoursPerDay}'),
                    _SavedPill(
                      label: savedPrefs.heavyTasksFirst
                          ? 'Heavy first'
                          : 'Light first',
                    ),
                    _SavedPill(
                      label: savedPrefs.lighterWeekends
                          ? 'Lighter weekends'
                          : 'Normal weekends',
                    ),
                    _SavedPill(
                      label:
                          'Sleep: ${_formatTime(TimeOfDay(hour: savedPrefs.idealSleepHour, minute: savedPrefs.idealSleepMinute))}',
                    ),
                    _SavedPill(
                      label:
                          'Wake: ${_formatTime(TimeOfDay(hour: savedPrefs.idealWakeHour, minute: savedPrefs.idealWakeMinute))}',
                    ),
                    _SavedPill(
                      label:
                          'Sleep buffer: ${savedPrefs.sleepProtectionBufferMinutes} min',
                    ),
                    _SavedPill(
                      label:
                          'Transition: ${savedPrefs.taskTransitionMinutes} min',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 56,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              onPressed: _save,
              child: const Text('Save Preferences'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PrefRow extends StatelessWidget {
  const _PrefRow({
    required this.title,
    required this.value,
    required this.onTap,
  });

  final String title;
  final String value;
  final VoidCallback onTap;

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
            Expanded(
              child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            Text(value, style: const TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }
}

class _SavedPill extends StatelessWidget {
  const _SavedPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF6C63FF).withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}