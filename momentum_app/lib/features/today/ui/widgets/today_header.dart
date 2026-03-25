import 'package:flutter/material.dart';
import 'package:momentum_app/app/theme/typography.dart';

class TodayHeader extends StatelessWidget {
  const TodayHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    final date =
        "${now.month}/${now.day}/${now.year}";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Today",
          style: AppTypography.headlineLarge,
        ),
        const SizedBox(height: 4),
        Text(
          date,
          style: AppTypography.bodyMedium,
        ),
      ],
    );
  }
}