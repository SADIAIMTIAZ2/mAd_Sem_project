import 'package:flutter/foundation.dart' hide Category;

import '../../data/database/default_data.dart';
import '../../data/models/category.dart';
import '../../data/models/money_transaction.dart';
import '../../data/models/tx_type.dart';
import '../../data/repositories/finance_repository.dart';
import '../../domain/analytics.dart';
import '../../domain/validators.dart';

class FinanceController extends ChangeNotifier {
  FinanceController(this._repo)
      : selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  final FinanceRepository _repo;

  bool isLoading = true;
  String? loadError;

  List<Category> categories = const [];
  List<MoneyTransaction> transactions = const [];
  Map<int, Category> categoryMap = const {};
  Map<String, String> _settings = const {};

  DateTime selectedMonth;

  // ---------------------------------------------------------------- lifecycle

  Future<void> init() async {
    try {
      await _repo.init();
      await _reload();
      loadError = null;
    } catch (e) {
      loadError = e.toString();
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> _reload() async {
    categories = await _repo.categories();
    transactions = await _repo.transactions();
    _settings = await _repo.settings();
    categoryMap = {
      for (final c in categories)
        if (c.id != null) c.id!: c,
    };
  }

  /// Runs a write, reloads state and returns an error message (null on success).
  Future<String?> _run(Future<void> Function() action) async {
    try {
      await action();
      await _reload();
      notifyListeners();
      return null;
    } on ValidationException catch (e) {
      return e.message;
    } catch (e) {
      return 'Something went wrong: $e';
    }
  }

  // ----------------------------------------------------------------- settings

  String get currencySymbol => _settings[SettingKeys.currency] ?? '\$';
  bool get darkMode => _settings[SettingKeys.darkMode] == '1';
  String get profileName => _settings[SettingKeys.profileName] ?? 'My Wallet';
  double get monthlyBudgetSetting =>
      double.tryParse(_settings[SettingKeys.monthlyBudget] ?? '') ?? 0;

  Future<String?> setCurrency(String symbol) =>
      _run(() => _repo.setSetting(SettingKeys.currency, symbol));

  Future<String?> setDarkMode(bool value) =>
      _run(() => _repo.setSetting(SettingKeys.darkMode, value ? '1' : '0'));

  Future<String?> setProfileName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 30) {
      return Future.value('Name must be 1 to 30 characters');
    }
    return _run(() => _repo.setSetting(SettingKeys.profileName, trimmed));
  }

  Future<String?> setMonthlyBudget(double value) =>
      _run(() => _repo.setMonthlyBudget(value));

  // ------------------------------------------------------------- transactions

  Future<String?> saveTransaction(MoneyTransaction t) =>
      _run(() => _repo.saveTransaction(t));

  Future<String?> deleteTransaction(int id) =>
      _run(() => _repo.deleteTransaction(id));

  // --------------------------------------------------------------- categories

  List<Category> categoriesOf(TxType type) =>
      categories.where((c) => c.type == type).toList();

  Future<String?> saveCategory(Category c) => _run(() => _repo.saveCategory(c));

  Future<String?> deleteCategory(int id) =>
      _run(() => _repo.deleteCategory(id));

  Future<String?> setCategoryBudget(int id, double limit) =>
      _run(() => _repo.setCategoryBudget(id, limit));

  // ------------------------------------------------------------- month / budget

  void selectMonth(DateTime month) {
    selectedMonth = DateTime(month.year, month.month);
    notifyListeners();
  }

  /// Current month and the 11 before it, newest first.
  List<DateTime> get recentMonths {
    final now = DateTime.now();
    return [for (var i = 0; i < 12; i++) DateTime(now.year, now.month - i)];
  }

  List<MoneyTransaction> get monthTransactions =>
      Analytics.inRange(transactions, Analytics.monthRange(selectedMonth));

  double get monthIncome => Analytics.total(monthTransactions, TxType.income);
  double get monthExpense => Analytics.total(monthTransactions, TxType.expense);

  List<BudgetStatus> get budgetStatuses =>
      Analytics.budgetStatuses(categories, monthTransactions);

  double get totalBudget =>
      Analytics.totalBudget(monthlyBudgetSetting, budgetStatuses);

  double get budgetProgress {
    final total = totalBudget;
    if (total <= 0) return 0;
    return (monthExpense / total).clamp(0.0, 1.0).toDouble();
  }

  // ------------------------------------------------------------------- backup

  Future<String> exportBackup() => _repo.exportJson();

  Future<String?> importBackup(String json) => _run(() => _repo.importJson(json));
}