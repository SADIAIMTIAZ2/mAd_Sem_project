import 'dart:convert';

import '../../domain/validators.dart';
import '../database/default_data.dart';
import '../database/local_store.dart';
import '../models/category.dart';
import '../models/money_transaction.dart';
import '../models/tx_type.dart';

class FinanceRepository {
  FinanceRepository(this._store);

  final LocalStore _store;

  Future<void> init() => _store.init();

  // --------------------------------------------------------------------- reads

  Future<List<Category>> categories() => _store.getCategories();

  Future<List<MoneyTransaction>> transactions() => _store.getTransactions();

  Future<Map<String, String>> settings() async {
    final stored = await _store.getAllSettings();
    return {...DefaultData.settings, ...stored};
  }

  // ------------------------------------------------------------- transactions

  Future<void> saveTransaction(MoneyTransaction transaction) async {
    final categories = await _store.getCategories();
    final error = Validators.transaction(transaction, categories);
    if (error != null) throw ValidationException(error);

    final clean = transaction.copyWith(
      title: transaction.title.trim(),
      note: transaction.note.trim(),
      amount: Validators.roundMoney(transaction.amount),
    );
    if (clean.id == null) {
      await _store.insertTransaction(clean);
    } else {
      await _store.updateTransaction(clean);
    }
  }

  Future<void> deleteTransaction(int id) => _store.deleteTransaction(id);

  // --------------------------------------------------------------- categories

  Future<void> saveCategory(Category category) async {
    final existing = await _store.getCategories();
    final error = Validators.category(category, existing);
    if (error != null) throw ValidationException(error);

    final clean = category.copyWith(name: category.name.trim());
    if (clean.id == null) {
      await _store.insertCategory(clean);
    } else {
      await _store.updateCategory(clean);
    }
  }

  Future<void> setCategoryBudget(int id, double limit) async {
    if (limit < 0 || limit >= Validators.maxAmount) {
      throw ValidationException('Enter a valid budget limit');
    }
    final existing = await _store.getCategories();
    final matches = existing.where((c) => c.id == id);
    if (matches.isEmpty) throw ValidationException('Category not found');
    await _store.updateCategory(
      matches.first.copyWith(budgetLimit: Validators.roundMoney(limit)),
    );
  }

  Future<void> deleteCategory(int id) async {
    final existing = await _store.getCategories();
    final matches = existing.where((c) => c.id == id);
    if (matches.isEmpty) throw ValidationException('Category not found');
    final category = matches.first;
    if (category.isFallback) {
      throw ValidationException('"${category.name}" is required and cannot be deleted');
    }
    final fallbacks =
        existing.where((c) => c.isFallback && c.type == category.type);
    if (fallbacks.isEmpty || fallbacks.first.id == null) {
      throw ValidationException('No fallback category available');
    }
    await _store.deleteCategory(id, fallbacks.first.id!);
  }

  // ----------------------------------------------------------------- settings

  Future<void> setSetting(String key, String value) =>
      _store.setSetting(key, value);

  Future<void> setMonthlyBudget(double value) async {
    if (value < 0 || value >= Validators.maxAmount) {
      throw ValidationException('Enter a valid budget');
    }
    await _store.setSetting(
      SettingKeys.monthlyBudget,
      Validators.roundMoney(value).toString(),
    );
  }

  // ------------------------------------------------------------------- backup

  Future<String> exportJson() async {
    final categories = await _store.getCategories();
    final transactions = await _store.getTransactions();
    final settings = await _store.getAllSettings();
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'spendly',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': categories.map((c) => c.toMap()).toList(),
      'transactions': transactions.map((t) => t.toMap()).toList(),
      'settings': settings,
    });
  }

  Future<void> importJson(String source) async {
    final Object? decoded = _decode(source);
    if (decoded is! Map<String, dynamic> || decoded['app'] != 'spendly') {
      throw ValidationException('This is not a Spendly backup file.');
    }

    late final List<Category> categories;
    late final List<MoneyTransaction> transactions;
    late final Map<String, String> settings;
    try {
      categories = (decoded['categories'] as List)
          .map((e) => Category.fromMap(e as Map<String, dynamic>))
          .toList();
      transactions = (decoded['transactions'] as List)
          .map((e) => MoneyTransaction.fromMap(e as Map<String, dynamic>))
          .toList();
      settings = (decoded['settings'] as Map)
          .map((k, v) => MapEntry(k.toString(), v.toString()));
    } catch (_) {
      throw ValidationException('The backup file is damaged or incompatible.');
    }

    final ids = <int>{};
    for (final c in categories) {
      if (c.id == null || !ids.add(c.id!)) {
        throw ValidationException('The backup contains invalid categories.');
      }
    }
    for (final type in TxType.values) {
      if (!categories.any((c) => c.isFallback && c.type == type)) {
        throw ValidationException('The backup is missing a required category.');
      }
    }
    for (final t in transactions) {
      if (!ids.contains(t.categoryId)) {
        throw ValidationException('The backup contains orphaned transactions.');
      }
    }

    await _store.replaceAll(
      categories: categories,
      transactions: transactions,
      settings: {...DefaultData.settings, ...settings},
    );
  }

  Object? _decode(String source) {
    try {
      return jsonDecode(source);
    } on FormatException {
      throw ValidationException('This file is not valid JSON.');
    }
  }
}
