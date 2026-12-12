import 'tx_type.dart';

/// Named MoneyTransaction to avoid clashing with sqflite's `Transaction`.
class MoneyTransaction {
  const MoneyTransaction({
    this.id,
    required this.title,
    this.note = '',
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.date,
    required this.createdAt,
  });

  final int? id;
  final String title;
  final String note;

  /// Always positive. The sign is derived from [type].
  final double amount;
  final TxType type;
  final int categoryId;
  final DateTime date;
  final DateTime createdAt;

  bool get isIncome => type == TxType.income;
  double get signedAmount => isIncome ? amount : -amount;

  MoneyTransaction copyWith({
    int? id,
    String? title,
    String? note,
    double? amount,
    TxType? type,
    int? categoryId,
    DateTime? date,
    DateTime? createdAt,
  }) {
    return MoneyTransaction(
      id: id ?? this.id,
      title: title ?? this.title,
      note: note ?? this.note,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Copy of this transaction without an id (used to re-insert after undo).
  MoneyTransaction withoutId() {
    return MoneyTransaction(
      title: title,
      note: note,
      amount: amount,
      type: type,
      categoryId: categoryId,
      date: date,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'title': title,
      'note': note,
      'amount': amount,
      'type': type.name,
      'category_id': categoryId,
      'date': date.millisecondsSinceEpoch,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory MoneyTransaction.fromMap(Map<String, dynamic> map) {
    return MoneyTransaction(
      id: (map['id'] as num?)?.toInt(),
      title: map['title'] as String,
      note: (map['note'] as String?) ?? '',
      amount: (map['amount'] as num).toDouble(),
      type: TxType.parse(map['type'] as String?),
      categoryId: (map['category_id'] as num).toInt(),
      date: DateTime.fromMillisecondsSinceEpoch((map['date'] as num).toInt()),
      createdAt:
          DateTime.fromMillisecondsSinceEpoch((map['created_at'] as num).toInt()),
    );
  }
}
