import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:momentum_app/data/models/user_preferences.dart';
import 'package:momentum_app/features/personalization/state/personalization_onboarding_provider.dart';
import 'package:momentum_app/features/personalization/state/user_preferences_provider.dart';

class PersonalizationOnboardingScreen extends ConsumerStatefulWidget {
  const PersonalizationOnboardingScreen({super.key});

  @override
  ConsumerState<PersonalizationOnboardingScreen> createState() =>
      _PersonalizationOnboardingScreenState();
}

class _PersonalizationOnboardingScreenState
    extends ConsumerState<PersonalizationOnboardingScreen> {
  int _step = 0;

  String _primaryFocus = 'balanced';
  double _hoursPerDay = 3;
  bool _heavyTasksFirst = true;
  bool _lighterWeekends = true;

  TimeOfDay _sleepTime = const TimeOfDay(hour: 23, minute: 0);
  TimeOfDay _wakeTime = const TimeOfDay(hour: 7, minute: 0);
  double _sleepBufferMinutes = 60;
  double _transitionMinutes = 15;

  final List<String> _titles = const [
    'What matters most right now?',
    'How many hours per day do you want to plan for?',
    'How do you want tasks arranged?',
    'How should weekends feel?',
    'What is your ideal sleep time?',
    'What is your ideal wake time?',
    'How much protected wind-down time do you want?',
    'How much transition time between tasks feels right?',
  ];

  final List<String> _subtitles = const [
    'This helps the planner prioritize the right type of tasks.',
    'This helps the planner avoid overloading your days.',
    'This affects how tasks are ordered in your planner.',
    'This helps the planner decide how much to load Saturdays and Sundays.',
    'The planner will avoid scheduling tasks too close to bedtime.',
    'The planner will avoid scheduling tasks too early after waking up.',
    'This creates a no-task zone before sleep and after waking.',
    'This prevents your schedule from feeling too cramped or robotic.',
  ];

  void _next() {
    if (_step < _titles.length - 1) {
      setState(() {
        _step++;
      });
    }
  }

  void _back() {
    if (_step > 0) {
      setState(() {
        _step--;
      });
    }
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

  Future<void> _finish() async {
    final prefsNotifier = ref.read(userPreferencesProvider.notifier);
    final onboardingNotifier =
        ref.read(personalizationOnboardingProvider.notifier);

    await prefsNotifier.updateAll(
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

    await onboardingNotifier.complete();

    if (!mounted) return;
context.go('/today');
  }

  Widget _focusOption({
    required String value,
    required String label,
    required IconData icon,
  }) {
    final selected = _primaryFocus == value;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        setState(() {
          _primaryFocus = value;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:
              selected ? Colors.white.withValues(alpha: 0.12) : Colors.white10,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? Colors.white54 : Colors.transparent,
          ),
        ),
        child: Row(
          children: [
            Icon(icon),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final suffix = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $suffix';
  }

  Widget _arrangementOption({
    required bool value,
    required String title,
    required String subtitle,
  }) {
    final selected = _heavyTasksFirst == value;

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        setState(() {
          _heavyTasksFirst = value;
        });
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:
              selected ? Colors.white.withValues(alpha: 0.12) : Colors.white10,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? Colors.white54 : Colors.transparent,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_step) {
      case 0:
        return Column(
          children: [
            _focusOption(
              value: 'study',
              label: 'Study',
              icon: Icons.menu_book_outlined,
            ),
            const SizedBox(height: 12),
            _focusOption(
              value: 'workout',
              label: 'Workout',
              icon: Icons.fitness_center,
            ),
            const SizedBox(height: 12),
            _focusOption(
              value: 'work',
              label: 'Work',
              icon: Icons.work_outline,
            ),
            const SizedBox(height: 12),
            _focusOption(
              value: 'balanced',
              label: 'Balanced',
              icon: Icons.balance,
            ),
          ],
        );

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_hoursPerDay.round()} hours/day',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Slider(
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
          ],
        );

      case 2:
        return Column(
          children: [
            _arrangementOption(
              value: true,
              title: 'Heavy tasks first',
              subtitle: 'Good for deep work earlier in the day or week.',
            ),
            _arrangementOption(
              value: false,
              title: 'Light tasks first',
              subtitle: 'Good for easier momentum and lower pressure.',
            ),
          ],
        );

      case 3:
        return Column(
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Keep weekends lighter'),
              subtitle: const Text(
                'Reduce the chance of stacking too much work on weekends.',
              ),
              value: _lighterWeekends,
              onChanged: (value) {
                setState(() {
                  _lighterWeekends = value;
                });
              },
            ),
          ],
        );

      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your ideal bedtime',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _pickSleepTime,
                child: Text(_formatTime(_sleepTime)),
              ),
            ),
          ],
        );

      case 5:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your ideal wake time',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _pickWakeTime,
                child: Text(_formatTime(_wakeTime)),
              ),
            ),
          ],
        );

      case 6:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_sleepBufferMinutes.round()} minute protected buffer',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Slider(
              value: _sleepBufferMinutes,
              min: 0,
              max: 120,
              divisions: 8,
              label: '${_sleepBufferMinutes.round()} min',
              onChanged: (value) {
                setState(() {
                  _sleepBufferMinutes = value;
                });
              },
            ),
          ],
        );

      case 7:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_transitionMinutes.round()} minute transition time',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Slider(
              value: _transitionMinutes,
              min: 0,
              max: 45,
              divisions: 9,
              label: '${_transitionMinutes.round()} min',
              onChanged: (value) {
                setState(() {
                  _transitionMinutes = value;
                });
              },
            ),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLastStep = _step == _titles.length - 1;
    final progress = (_step + 1) / _titles.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Planner Setup'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 24),
            Text(
              'Step ${_step + 1} of ${_titles.length}',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 8),
            Text(
              _titles[_step],
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _subtitles[_step],
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 28),
            Expanded(
              child: ListView(
                children: [
                  _buildStepContent(),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (_step > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _back,
                      child: const Text('Back'),
                    ),
                  ),
                if (_step > 0) const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isLastStep ? _finish : _next,
                    child: Text(isLastStep ? 'Finish' : 'Next'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}