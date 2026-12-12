import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/category.dart';
import '../models/money_transaction.dart';
import 'default_data.dart';
import 'local_store.dart';

class SqliteStore implements LocalStore {
  static const String _dbName = 'spendly.db';
  static const int _dbVersion = 1;

  /// Add one entry per new schema version, e.g.
  /// `2: (db) => db.execute('ALTER TABLE transactions ADD COLUMN tag TEXT')`.
  static final Map<int, Future<void> Function(Database db)> _migrations = {};

  Database? _db;

  Database get _database {
    final db = _db;
    if (db == null) {
      throw StateError('Database has not been initialised. Call init() first.');
    }
    return db;
  }

  @override
  Future<void> init() async {
    if (_db != null) return;
    final path = p.join(await getDatabasesPath(), _dbName);
    _db = await openDatabase(
      path,
      version: _dbVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  static Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color INTEGER NOT NULL,
        type TEXT NOT NULL,
        budget_limit REAL NOT NULL DEFAULT 0,
        is_fallback INTEGER NOT NULL DEFAULT 0,
        UNIQUE (name, type)
      )
    ''');
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        date INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE RESTRICT
      )
    ''');
    await db.execute('CREATE INDEX idx_transactions_date ON transactions (date)');
    await db.execute(
        'CREATE INDEX idx_transactions_category ON transactions (category_id)');
    await db.execute('''
      CREATE TABLE settings (
        setting_key TEXT PRIMARY KEY,
        setting_value TEXT NOT NULL
      )
    ''');

    final batch = db.batch();
    for (final category in DefaultData.categories) {
      batch.insert('categories', category.toMap());
    }
    DefaultData.settings.forEach((key, value) {
      batch.insert('settings', {'setting_key': key, 'setting_value': value});
    });
    await batch.commit(noResult: true);
  }

  static Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    for (var version = oldVersion + 1; version <= newVersion; version++) {
      final migration = _migrations[version];
      if (migration != null) {
        await migration(db);
      }
    }
  }

  // ---------------------------------------------------------------- categories

  @override
  Future<List<Category>> getCategories() async {
    final rows = await _database.query('categories', orderBy: 'id ASC');
    return rows.map(Category.fromMap).toList();
  }

  @override
  Future<int> insertCategory(Category category) {
    return _database.insert('categories', category.toMap());
  }

  @override
  Future<void> updateCategory(Category category) async {
    final values = category.toMap()..remove('id');
    await _database.update(
      'categories',
      values,
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  @override
  Future<void> deleteCategory(int id, int fallbackId) async {
    await _database.transaction((txn) async {
      await txn.update(
        'transactions',
        {'category_id': fallbackId},
        where: 'category_id = ?',
        whereArgs: [id],
      );
      await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
    });
  }

  // -------------------------------------------------------------- transactions

  @override
  Future<List<MoneyTransaction>> getTransactions() async {
    final rows = await _database.query(
      'transactions',
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(MoneyTransaction.fromMap).toList();
  }

  @override
  Future<int> insertTransaction(MoneyTransaction transaction) {
    return _database.insert('transactions', transaction.toMap());
  }

  @override
  Future<void> updateTransaction(MoneyTransaction transaction) async {
    final values = transaction.toMap()..remove('id');
    await _database.update(
      'transactions',
      values,
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  @override
  Future<void> deleteTransaction(int id) async {
    await _database.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // ------------------------------------------------------------------ settings

  @override
  Future<Map<String, String>> getAllSettings() async {
    final rows = await _database.query('settings');
    return {
      for (final row in rows)
        row['setting_key'] as String: row['setting_value'] as String,
    };
  }

  @override
  Future<void> setSetting(String key, String value) async {
    await _database.insert(
      'settings',
      {'setting_key': key, 'setting_value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ------------------------------------------------------------------- restore

  @override
  Future<void> replaceAll({
    required List<Category> categories,
    required List<MoneyTransaction> transactions,
    required Map<String, String> settings,
  }) async {
    await _database.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('categories');
      await txn.delete('settings');

      final batch = txn.batch();
      for (final category in categories) {
        batch.insert('categories', category.toMap());
      }
      for (final transaction in transactions) {
        batch.insert('transactions', transaction.toMap());
      }
      settings.forEach((key, value) {
        batch.insert('settings', {'setting_key': key, 'setting_value': value});
      });
      await batch.commit(noResult: true);
    });
  }
}
