import '../models/category.dart';
import '../models/money_transaction.dart';

/// Raw persistence contract. [SqliteStore] is the real implementation;
/// [MemoryStore] exists only so the UI can be previewed in Chrome.
abstract class LocalStore {
  Future<void> init();

  Future<List<Category>> getCategories();
  Future<int> insertCategory(Category category);
  Future<void> updateCategory(Category category);

  /// Deletes [id] after moving its transactions to [fallbackId].
  Future<void> deleteCategory(int id, int fallbackId);

  Future<List<MoneyTransaction>> getTransactions();
  Future<int> insertTransaction(MoneyTransaction transaction);
  Future<void> updateTransaction(MoneyTransaction transaction);
  Future<void> deleteTransaction(int id);

  Future<Map<String, String>> getAllSettings();
  Future<void> setSetting(String key, String value);

  /// Replaces every row (used by restore).
  Future<void> replaceAll({
    required List<Category> categories,
    required List<MoneyTransaction> transactions,
    required Map<String, String> settings,
  });
}
