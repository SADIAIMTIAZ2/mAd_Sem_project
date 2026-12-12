import '../data/models/category.dart';
import '../data/models/money_transaction.dart';

class ValidationException implements Exception {
  ValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class Validators {
  const Validators._();

  static const double maxAmount = 1000000000000;

  static double? parseAmount(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.replaceAll(',', '').trim();
    if (cleaned.isEmpty) return null;
    final parsed = double.tryParse(cleaned);
    if (parsed == null || !parsed.isFinite) return null;
    return parsed;
  }

  static double roundMoney(double value) {
    if (!value.isFinite) return 0;
    return (value * 100).round() / 100;
  }

  static String? amountField(String? raw) {
    final value = parseAmount(raw);
    if (value == null) return 'Enter a valid amount';
    if (value <= 0) return 'Amount must be greater than zero';
    if (value >= maxAmount) return 'Amount is too large';
    return null;
  }

  /// Empty is allowed and means "no limit" (0).
  static String? budgetField(String? raw) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty) return null;
    final value = parseAmount(text);
    if (value == null) return 'Enter a valid amount';
    if (value < 0) return 'Amount cannot be negative';
    if (value >= maxAmount) return 'Amount is too large';
    return null;
  }

  static String? titleField(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return 'Enter a name';
    if (value.length > 60) return 'Keep the name under 60 characters';
    return null;
  }

  static String? transaction(MoneyTransaction t, List<Category> categories) {
    final titleError = titleField(t.title);
    if (titleError != null) return titleError;
    if (!t.amount.isFinite || t.amount <= 0) {
      return 'Amount must be greater than zero';
    }
    if (t.amount >= maxAmount) return 'Amount is too large';
    if (t.note.length > 200) {
      return 'Description is too long (max 200 characters)';
    }
    final matches =
        categories.where((c) => c.id != null && c.id == t.categoryId);
    if (matches.isEmpty) return 'Pick a category';
    if (matches.first.type != t.type) {
      return 'Category does not match the transaction type';
    }
    return null;
  }

  static String? category(Category category, List<Category> existing) {
    final name = category.name.trim();
    if (name.isEmpty) return 'Enter a category name';
    if (name.length > 24) return 'Keep the name under 24 characters';
    if (!category.budgetLimit.isFinite || category.budgetLimit < 0) {
      return 'Budget limit cannot be negative';
    }
    if (category.budgetLimit >= maxAmount) return 'Budget limit is too large';

    final duplicate = existing.any(
      (c) =>
          c.id != category.id &&
          c.type == category.type &&
          c.name.trim().toLowerCase() == name.toLowerCase(),
    );
    if (duplicate) {
      return 'A ${category.type.name} category named "$name" already exists';
    }
    return null;
  }
}