import 'package:flutter/material.dart';

import '../../core/theme.dart';

class BudgetBar extends StatelessWidget {
  const BudgetBar({
    super.key,
    required this.value,
    this.color,
    this.height = 8,
    this.trackColor,
  });

  final double value;
  final Color? color;
  final double height;
  final Color? trackColor;

  /// Green while comfortable, orange when close to the limit, red when exceeded.
  static Color colorFor(double progress, {bool over = false}) {
    if (over || progress >= 1) return AppColors.expense;
    if (progress >= 0.8) return AppColors.warning;
    return AppColors.income;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0).toDouble(),
        minHeight: height,
        color: color ?? colorFor(value),
        backgroundColor: trackColor ?? scheme.surfaceContainerHighest,
      ),
    );
  }
}
