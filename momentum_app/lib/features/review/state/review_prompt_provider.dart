import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:momentum_app/core/storage/shared_pref_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

final reviewPromptProvider =
    StateNotifierProvider<ReviewPromptNotifier, ReviewPromptState>((ref) {
  final prefs = ref.read(sharedPrefsProvider);
  return ReviewPromptNotifier(prefs);
});

class ReviewPromptNotifier extends StateNotifier<ReviewPromptState> {
  ReviewPromptNotifier(this._prefs) : super(ReviewPromptState.initial()) {
    _hydrate();
  }

  final SharedPreferences _prefs;
  static const _storageKey = 'review_prompt_state_v1';

  Future<void> _hydrate() async {
    await _prefs.reload();
    final raw = _prefs.getString(_storageKey);

    if (raw == null || raw.isEmpty) {
      state = ReviewPromptState.initial();
      await _save();
      return;
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      state = ReviewPromptState.fromMap(decoded);
    } catch (_) {
      state = ReviewPromptState.initial();
      await _save();
    }
  }

  Future<void> _save() async {
    await _prefs.setString(_storageKey, jsonEncode(state.toMap()));
    await _prefs.reload();
  }

  Future<void> registerAppOpen() async {
    state = state.copyWith(appOpenCount: state.appOpenCount + 1);
    await _save();
  }

  Future<void> registerTaskCompleted() async {
    state = state.copyWith(completedTaskCount: state.completedTaskCount + 1);
    await _save();
  }

  bool shouldPrompt() {
    if (state.neverAskAgain) return false;
    if (state.hasReviewed) return false;
    if (state.lastPromptAt != null) {
      final now = DateTime.now();
      final difference = now.difference(state.lastPromptAt!);
      if (difference.inDays < 7) return false;
    }

    final enoughAppOpens = state.appOpenCount >= 6;
    final enoughCompletions = state.completedTaskCount >= 8;

    return enoughAppOpens && enoughCompletions;
  }

  Future<void> markPromptShown() async {
    state = state.copyWith(lastPromptAt: DateTime.now());
    await _save();
  }

  Future<void> markReviewed() async {
    state = state.copyWith(
      hasReviewed: true,
      lastPromptAt: DateTime.now(),
    );
    await _save();
  }

  Future<void> askLater() async {
    state = state.copyWith(lastPromptAt: DateTime.now());
    await _save();
  }

  Future<void> neverAskAgain() async {
    state = state.copyWith(
      neverAskAgain: true,
      lastPromptAt: DateTime.now(),
    );
    await _save();
  }

  Future<void> reset() async {
    state = ReviewPromptState.initial();
    await _save();
  }
}

class ReviewPromptState {
  final int appOpenCount;
  final int completedTaskCount;
  final bool hasReviewed;
  final bool neverAskAgain;
  final DateTime? lastPromptAt;

  const ReviewPromptState({
    required this.appOpenCount,
    required this.completedTaskCount,
    required this.hasReviewed,
    required this.neverAskAgain,
    required this.lastPromptAt,
  });

  factory ReviewPromptState.initial() {
    return const ReviewPromptState(
      appOpenCount: 0,
      completedTaskCount: 0,
      hasReviewed: false,
      neverAskAgain: false,
      lastPromptAt: null,
    );
  }

  ReviewPromptState copyWith({
    int? appOpenCount,
    int? completedTaskCount,
    bool? hasReviewed,
    bool? neverAskAgain,
    DateTime? lastPromptAt,
  }) {
    return ReviewPromptState(
      appOpenCount: appOpenCount ?? this.appOpenCount,
      completedTaskCount: completedTaskCount ?? this.completedTaskCount,
      hasReviewed: hasReviewed ?? this.hasReviewed,
      neverAskAgain: neverAskAgain ?? this.neverAskAgain,
      lastPromptAt: lastPromptAt ?? this.lastPromptAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'appOpenCount': appOpenCount,
      'completedTaskCount': completedTaskCount,
      'hasReviewed': hasReviewed,
      'neverAskAgain': neverAskAgain,
      'lastPromptAt': lastPromptAt?.toIso8601String(),
    };
  }

  factory ReviewPromptState.fromMap(Map<String, dynamic> map) {
    return ReviewPromptState(
      appOpenCount: map['appOpenCount'] as int? ?? 0,
      completedTaskCount: map['completedTaskCount'] as int? ?? 0,
      hasReviewed: map['hasReviewed'] as bool? ?? false,
      neverAskAgain: map['neverAskAgain'] as bool? ?? false,
      lastPromptAt: map['lastPromptAt'] is String &&
              (map['lastPromptAt'] as String).isNotEmpty
          ? DateTime.tryParse(map['lastPromptAt'] as String)
          : null,
    );
  }
}