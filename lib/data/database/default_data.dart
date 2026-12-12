import '../models/category.dart';
import '../models/tx_type.dart';

class SettingKeys {
  const SettingKeys._();

  static const String currency = 'currency';
  static const String darkMode = 'dark_mode';
  static const String profileName = 'profile_name';
  static const String monthlyBudget = 'monthly_budget';
}

class DefaultData {
  const DefaultData._();

  static const List<Category> categories = [
    Category(
        name: 'Food & Dining',
        iconKey: 'restaurant',
        colorValue: 0xFFF59E0B,
        type: TxType.expense),
    Category(
        name: 'Transport',
        iconKey: 'directions_bus',
        colorValue: 0xFF3B82F6,
        type: TxType.expense),
    Category(
        name: 'Shopping',
        iconKey: 'shopping_bag',
        colorValue: 0xFFEC4899,
        type: TxType.expense),
    Category(
        name: 'Bills',
        iconKey: 'receipt_long',
        colorValue: 0xFF10B981,
        type: TxType.expense),
    Category(
        name: 'Entertainment',
        iconKey: 'movie',
        colorValue: 0xFF8B5CF6,
        type: TxType.expense),
    Category(
        name: 'Health',
        iconKey: 'health',
        colorValue: 0xFFEF4444,
        type: TxType.expense),
    Category(
        name: 'Education',
        iconKey: 'school',
        colorValue: 0xFF6366F1,
        type: TxType.expense),
    Category(
        name: 'Other',
        iconKey: 'category',
        colorValue: 0xFF64748B,
        type: TxType.expense,
        isFallback: true),
    Category(
        name: 'Salary',
        iconKey: 'payments',
        colorValue: 0xFF10B981,
        type: TxType.income),
    Category(
        name: 'Freelance',
        iconKey: 'work',
        colorValue: 0xFF3B82F6,
        type: TxType.income),
    Category(
        name: 'Gift',
        iconKey: 'card_giftcard',
        colorValue: 0xFFEC4899,
        type: TxType.income),
    Category(
        name: 'Other Income',
        iconKey: 'savings',
        colorValue: 0xFF64748B,
        type: TxType.income,
        isFallback: true),
  ];

  static const Map<String, String> settings = {
    SettingKeys.currency: '\$',
    SettingKeys.darkMode: '0',
    SettingKeys.profileName: 'My Wallet',
    SettingKeys.monthlyBudget: '0',
  };
}
