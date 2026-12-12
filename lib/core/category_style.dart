import 'package:flutter/material.dart';

class CategoryStyle {
  const CategoryStyle._();

  static const Map<String, IconData> icons = {
    'restaurant': Icons.restaurant,
    'directions_bus': Icons.directions_bus,
    'shopping_bag': Icons.shopping_bag,
    'receipt_long': Icons.receipt_long,
    'movie': Icons.movie,
    'health': Icons.favorite,
    'school': Icons.school,
    'category': Icons.category,
    'payments': Icons.payments,
    'work': Icons.work,
    'card_giftcard': Icons.card_giftcard,
    'savings': Icons.savings,
    'home': Icons.home,
    'flight': Icons.flight,
    'fitness': Icons.fitness_center,
    'pets': Icons.pets,
    'phone': Icons.phone_android,
    'coffee': Icons.local_cafe,
    'car': Icons.directions_car,
    'game': Icons.sports_esports,
  };

  static const List<int> colors = [
    0xFFF59E0B,
    0xFF3B82F6,
    0xFFEC4899,
    0xFF8B5CF6,
    0xFF10B981,
    0xFFEF4444,
    0xFF06B6D4,
    0xFF6366F1,
    0xFF84CC16,
    0xFF64748B,
  ];

  static IconData iconFor(String key) => icons[key] ?? Icons.category;
}

class Currency {
  const Currency(this.code, this.name, this.symbol);

  final String code;
  final String name;
  final String symbol;
}

class Currencies {
  const Currencies._();

  static const List<Currency> all = [
    Currency('USD', 'US Dollar', '\$'),
    Currency('EUR', 'Euro', '€'),
    Currency('GBP', 'British Pound', '£'),
    Currency('PKR', 'Pakistani Rupee', 'Rs '),
    Currency('INR', 'Indian Rupee', '₹'),
    Currency('TRY', 'Turkish Lira', '₺'),
    Currency('SAR', 'Saudi Riyal', 'SR '),
    Currency('AED', 'UAE Dirham', 'AED '),
    Currency('CAD', 'Canadian Dollar', 'C\$'),
    Currency('AUD', 'Australian Dollar', 'A\$'),
    Currency('JPY', 'Japanese Yen', '¥'),
  ];
}
