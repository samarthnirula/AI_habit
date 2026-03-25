import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/storage/shared_pref_provider.dart';
import 'package:momentum_app/data/models/subscription_status.dart';
import 'package:shared_preferences/shared_preferences.dart';

final subscriptionProvider =
    StateNotifierProvider<SubscriptionNotifier, SubscriptionStatus>((ref) {
  final prefs = ref.read(sharedPrefsProvider);
  return SubscriptionNotifier(prefs);
});

class SubscriptionNotifier extends StateNotifier<SubscriptionStatus> {
  SubscriptionNotifier(this._prefs) : super(SubscriptionStatus.free()) {
    _hydrate();
  }

  final SharedPreferences _prefs;
  static const _storageKey = 'subscription_status_v1';

  Future<void> _hydrate() async {
    await _prefs.reload();
    final raw = _prefs.getString(_storageKey);

    if (raw == null || raw.isEmpty) {
      state = SubscriptionStatus.free();
      await _save();
      return;
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      state = SubscriptionStatus.fromMap(decoded);
    } catch (_) {
      state = SubscriptionStatus.free();
      await _save();
    }
  }

  Future<void> _save() async {
    await _prefs.setString(_storageKey, jsonEncode(state.toMap()));
    await _prefs.reload();
  }

  Future<void> activatePro({String planName = 'Momentum Pro'}) async {
    state = SubscriptionStatus(
      isPro: true,
      planName: planName,
      activatedAt: DateTime.now(),
    );
    await _save();
  }

  Future<void> downgradeToFree() async {
    state = SubscriptionStatus.free();
    await _save();
  }

  Future<void> reset() async {
    state = SubscriptionStatus.free();
    await _save();
  }
}