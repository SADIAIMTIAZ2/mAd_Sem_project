import 'package:flutter/material.dart';

import '../../data/models/category.dart';

class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({super.key, required this.category, this.size = 44});

  final Category? category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = category?.color ?? Colors.grey;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(category?.icon ?? Icons.category, color: color, size: size * 0.5),
    );
  }
}
