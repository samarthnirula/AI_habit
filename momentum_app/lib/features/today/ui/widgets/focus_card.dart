import 'package:flutter/material.dart';
import 'package:momentum_app/app/theme/colors.dart';
import 'package:momentum_app/app/theme/typography.dart';

class FocusCard extends StatelessWidget {
  const FocusCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          Text(
            "Daily Focus",
            style: AppTypography.headlineMedium,
          ),
          SizedBox(height: 8),
          Text(
            "Finish your most important task first.",
            style: AppTypography.bodyMedium,
          ),
        ],
      ),
    );
  }
}