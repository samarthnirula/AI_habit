import 'package:flutter/material.dart';
import 'package:momentum_app/app/theme/typography.dart';

class TaskSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const TaskSection({
    super.key,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.headlineMedium,
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }
}