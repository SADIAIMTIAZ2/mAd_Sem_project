import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/data/models/category.dart';
import 'package:spendly/data/models/money_transaction.dart';
import 'package:spendly/data/models/tx_type.dart';
import 'package:spendly/domain/analytics.dart';
import 'package:spendly/domain/validators.dart';

MoneyTransaction tx(double amount, TxType type, int categoryId, DateTime date) {
  return MoneyTransaction(
    title: 't',
    amount: amount,
    type: type,
    categoryId: categoryId,
    date: date,
    createdAt: date,
  );
}

void main() {
  const food = Category(
      id: 1, name: 'Food', iconKey: 'restaurant', colorValue: 0xFFF59E0B, type: TxType.expense);
  const bus = Category(
      id: 2, name: 'Bus', iconKey: 'directions_bus', colorValue: 0xFF3B82F6, type: TxType.expense);
  final day = DateTime(2026, 12, 11, 10);

  group('Analytics', () {
    test('totals and balance', () {
      final txs = [
        tx(100, TxType.income, 9, day),
        tx(30, TxType.expense, 1, day),
        tx(20, TxType.expense, 2, day),
      ];
      expect(Analytics.total(txs, TxType.income), 100);
      expect(Analytics.total(txs, TxType.expense), 50);
      expect(Analytics.balance(txs), 50);
    });

    test('breakdown percentages are sorted and sum to 100', () {
      final txs = [
        tx(75, TxType.expense, 1, day),
        tx(25, TxType.expense, 2, day),
        tx(500, TxType.income, 9, day),
      ];
      final slices = Analytics.breakdown(txs, {1: food, 2: bus});
      expect(slices.length, 2);
      expect(slices.first.category.name, 'Food');
      expect(slices.first.percent, 75);
      expect(slices.fold<double>(0, (a, s) => a + s.percent), 100);
    });

    test('weekly range starts on Monday', () {
      final range = Analytics.periodRange(ReportPeriod.weekly, DateTime(2026, 12, 11));
      expect(range.start, DateTime(2026, 12, 7));
      expect(range.end, DateTime(2026, 12, 14));
    });

    test('budget status flags overspending', () {
      final limited = food.copyWith(budgetLimit: 50);
      final statuses = Analytics.budgetStatuses(
        [limited, bus],
        [tx(60, TxType.expense, 1, day)],
      );
      expect(statuses.first.isOver, isTrue);
      expect(statuses.first.progress, 1.0);
      expect(statuses.last.hasLimit, isFalse);
    });

    test('monthly buckets group by week of month', () {
      final range = Analytics.monthRange(DateTime(2026, 12, 1));
      final buckets = Analytics.buckets(
        [tx(10, TxType.expense, 1, DateTime(2026, 12, 2)), tx(5, TxType.income, 9, DateTime(2026, 12, 9))],
        ReportPeriod.monthly,
        range,
      );
      expect(buckets.length, 5);
      expect(buckets[0].expense, 10);
      expect(buckets[1].income, 5);
    });
  });

  group('Validators', () {
    test('rejects zero and invalid amounts', () {
      expect(Validators.amountField('0'), isNotNull);
      expect(Validators.amountField('abc'), isNotNull);
      expect(Validators.amountField('12.50'), isNull);
    });

    test('rejects duplicate category names', () {
      const dup = Category(
          name: 'food', iconKey: 'category', colorValue: 0xFF000000, type: TxType.expense);
      expect(Validators.category(dup, [food]), isNotNull);
    });
  });
}
