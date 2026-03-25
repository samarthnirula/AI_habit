import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/storage/shared_pref_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

final personalizationOnboardingProvider =
    StateNotifierProvider<PersonalizationOnboardingNotifier, bool>((ref) {
  final prefs = ref.read(sharedPrefsProvider);
  return PersonalizationOnboardingNotifier(prefs);
});

class PersonalizationOnboardingNotifier extends StateNotifier<bool> {
  PersonalizationOnboardingNotifier(this._prefs) : super(false) {
    _hydrate();
  }

  final SharedPreferences _prefs;
  static const _storageKey = 'personalization_onboarding_done_v2';

  Future<void> _hydrate() async {
    await _prefs.reload();
    state = _prefs.getBool(_storageKey) ?? false;
  }

  Future<void> complete() async {
    state = true;
    await _prefs.setBool(_storageKey, true);
    await _prefs.reload();
  }

  Future<void> reset() async {
    state = false;
    await _prefs.setBool(_storageKey, false);
    await _prefs.reload();
  }
}