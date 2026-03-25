import 'package:flutter/material.dart';
import 'package:momentum_app/app/theme/colors.dart';
import 'package:momentum_app/app/theme/typography.dart';
import 'package:momentum_app/data/models/habit.dart';

class HabitPreviewCard extends StatelessWidget {
  final Habit habit;
  final VoidCallback onTap;

  const HabitPreviewCard({
    super.key,
    required this.habit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(
              habit.completedToday
                  ? Icons.check_circle
                  : Icons.check_circle_outline,
              color: habit.completedToday
                  ? AppColors.primary
                  : AppColors.secondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                habit.title,
                style: AppTypography.bodyLarge.copyWith(
                  decoration:
                      habit.completedToday ? TextDecoration.lineThrough : null,
                  color: habit.completedToday
                      ? AppColors.textSecondary
                      : AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${habit.streak}🔥',
              style: AppTypography.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}