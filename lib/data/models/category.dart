import 'package:flutter/material.dart';

import '../../core/category_style.dart';
import 'tx_type.dart';

class Category {
  const Category({
    this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
    required this.type,
    this.budgetLimit = 0,
    this.isFallback = false,
  });

  final int? id;
  final String name;
  final String iconKey;
  final int colorValue;
  final TxType type;
  final double budgetLimit;

  /// The "Other" categories receive transactions when another category is deleted.
  final bool isFallback;

  Color get color => Color(colorValue);
  IconData get icon => CategoryStyle.iconFor(iconKey);

  Category copyWith({
    int? id,
    String? name,
    String? iconKey,
    int? colorValue,
    TxType? type,
    double? budgetLimit,
    bool? isFallback,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      type: type ?? this.type,
      budgetLimit: budgetLimit ?? this.budgetLimit,
      isFallback: isFallback ?? this.isFallback,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'icon_key': iconKey,
      'color': colorValue,
      'type': type.name,
      'budget_limit': budgetLimit,
      'is_fallback': isFallback ? 1 : 0,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: (map['id'] as num?)?.toInt(),
      name: map['name'] as String,
      iconKey: map['icon_key'] as String,
      colorValue: (map['color'] as num).toInt(),
      type: TxType.parse(map['type'] as String?),
      budgetLimit: (map['budget_limit'] as num?)?.toDouble() ?? 0,
      isFallback: (map['is_fallback'] as num?)?.toInt() == 1,
    );
  }
}
