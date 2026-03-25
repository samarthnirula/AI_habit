class SubscriptionStatus {
  final bool isPro;
  final String planName;
  final DateTime? activatedAt;

  const SubscriptionStatus({
    required this.isPro,
    required this.planName,
    required this.activatedAt,
  });

  factory SubscriptionStatus.free() {
    return const SubscriptionStatus(
      isPro: false,
      planName: 'Free',
      activatedAt: null,
    );
  }

  SubscriptionStatus copyWith({
    bool? isPro,
    String? planName,
    DateTime? activatedAt,
  }) {
    return SubscriptionStatus(
      isPro: isPro ?? this.isPro,
      planName: planName ?? this.planName,
      activatedAt: activatedAt ?? this.activatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'isPro': isPro,
      'planName': planName,
      'activatedAt': activatedAt?.toIso8601String(),
    };
  }

  factory SubscriptionStatus.fromMap(Map<String, dynamic> map) {
    return SubscriptionStatus(
      isPro: map['isPro'] as bool? ?? false,
      planName: map['planName'] as String? ?? 'Free',
      activatedAt: map['activatedAt'] is String &&
              (map['activatedAt'] as String).isNotEmpty
          ? DateTime.tryParse(map['activatedAt'] as String)
          : null,
    );
  }
}