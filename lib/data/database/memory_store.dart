import '../models/category.dart';
import '../models/money_transaction.dart';
import '../models/tx_type.dart';
import 'default_data.dart';
import 'local_store.dart';

/// Used only when running on the web (sqflite does not work in Chrome).
/// Holds sample data in memory so the layout can be inspected.
class MemoryStore implements LocalStore {
  final List<Category> _categories = [];
  final List<MoneyTransaction> _transactions = [];
  final Map<String, String> _settings = {};
  int _nextCategoryId = 1;
  int _nextTransactionId = 1;
  bool _ready = false;

  @override
  Future<void> init() async {
    if (_ready) return;
    _ready = true;
    for (final category in DefaultData.categories) {
      _categories.add(category.copyWith(id: _nextCategoryId++));
    }
    _settings.addAll(DefaultData.settings);
    _settings[SettingKeys.monthlyBudget] = '2300';
    _seedSamples();
  }

  void _seedSamples() {
    final now = DateTime.now();

    void add(String title, double amount, TxType type, String category,
        int daysAgo, String note) {
      final cat = _categories.firstWhere((c) => c.name == category && c.type == type);
      final day = DateTime(now.year, now.month, now.day - daysAgo, 12, 30);
      _transactions.add(MoneyTransaction(
        id: _nextTransactionId++,
        title: title,
        note: note,
        amount: amount,
        type: type,
        categoryId: cat.id!,
        date: day,
        createdAt: day,
      ));
    }

    add('Monthly salary', 3000, TxType.income, 'Salary', 0, 'Monthly salary');
    add('Dinner', 45.5, TxType.expense, 'Food & Dining', 1, 'Italian restaurant');
    add('New sneakers', 120, TxType.expense, 'Shopping', 2, '');
    add('Logo project', 850, TxType.income, 'Freelance', 3, 'Project payment');
    add('Uber ride', 15, TxType.expense, 'Transport', 3, '');
    add('Electricity', 90, TxType.expense, 'Bills', 4, '');
    add('Cinema', 24, TxType.expense, 'Entertainment', 5, '');
  }

  @override
  Future<List<Category>> getCategories() async => List<Category>.of(_categories);

  @override
  Future<int> insertCategory(Category category) async {
    final id = _nextCategoryId++;
    _categories.add(category.copyWith(id: id));
    return id;
  }

  @override
  Future<void> updateCategory(Category category) async {
    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index >= 0) _categories[index] = category;
  }

  @override
  Future<void> deleteCategory(int id, int fallbackId) async {
    for (var i = 0; i < _transactions.length; i++) {
      if (_transactions[i].categoryId == id) {
        _transactions[i] = _transactions[i].copyWith(categoryId: fallbackId);
      }
    }
    _categories.removeWhere((c) => c.id == id);
  }

  @override
  Future<List<MoneyTransaction>> getTransactions() async {
    final list = List<MoneyTransaction>.of(_transactions);
    list.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return list;
  }

  @override
  Future<int> insertTransaction(MoneyTransaction transaction) async {
    final id = _nextTransactionId++;
    _transactions.add(transaction.copyWith(id: id));
    return id;
  }

  @override
  Future<void> updateTransaction(MoneyTransaction transaction) async {
    final index = _transactions.indexWhere((t) => t.id == transaction.id);
    if (index >= 0) _transactions[index] = transaction;
  }

  @override
  Future<void> deleteTransaction(int id) async {
    _transactions.removeWhere((t) => t.id == id);
  }

  @override
  Future<Map<String, String>> getAllSettings() async => Map<String, String>.of(_settings);

  @override
  Future<void> setSetting(String key, String value) async {
    _settings[key] = value;
  }

  @override
  Future<void> replaceAll({
    required List<Category> categories,
    required List<MoneyTransaction> transactions,
    required Map<String, String> settings,
  }) async {
    _categories
      ..clear()
      ..addAll(categories);
    _transactions
      ..clear()
      ..addAll(transactions);
    _settings
      ..clear()
      ..addAll(settings);
    _nextCategoryId =
        _categories.fold<int>(0, (m, c) => (c.id ?? 0) > m ? (c.id ?? 0) : m) + 1;
    _nextTransactionId =
        _transactions.fold<int>(0, (m, t) => (t.id ?? 0) > m ? (t.id ?? 0) : m) + 1;
  }
}
