import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/storage/shared_pref_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

final startupProvider =
    StateNotifierProvider<StartupNotifier, StartupState>((ref) {
  final prefs = ref.read(sharedPrefsProvider);
  return StartupNotifier(prefs);
});

class StartupNotifier extends StateNotifier<StartupState> {
  StartupNotifier(this._prefs) : super(const StartupState.loading()) {
    _hydrate();
  }

  final SharedPreferences _prefs;

  static const _welcomeSeenKey = 'startup_welcome_seen_v1';

  Future<void> _hydrate() async {
    await _prefs.reload();

    final hasSeenWelcome = _prefs.getBool(_welcomeSeenKey) ?? false;

    state = StartupState.ready(
      hasSeenWelcome: hasSeenWelcome,
    );
  }

  Future<void> completeWelcome() async {
    await _prefs.setBool(_welcomeSeenKey, true);
    await _prefs.reload();

    state = const StartupState.ready(
      hasSeenWelcome: true,
    );
  }

  Future<void> resetWelcome() async {
    await _prefs.setBool(_welcomeSeenKey, false);
    await _prefs.reload();

    state = const StartupState.ready(
      hasSeenWelcome: false,
    );
  }
}

class StartupState {
  final bool isLoading;
  final bool hasSeenWelcome;

  const StartupState._({
    required this.isLoading,
    required this.hasSeenWelcome,
  });

  const StartupState.loading()
      : this._(
          isLoading: true,
          hasSeenWelcome: false,
        );

  const StartupState.ready({
    required bool hasSeenWelcome,
  }) : this._(
          isLoading: false,
          hasSeenWelcome: hasSeenWelcome,
        );
}