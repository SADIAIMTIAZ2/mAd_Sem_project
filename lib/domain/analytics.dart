import '../data/models/category.dart';
import '../data/models/money_transaction.dart';
import '../data/models/tx_type.dart';

enum ReportPeriod {
  weekly,
  monthly,
  yearly;

  String get label {
    switch (this) {
      case ReportPeriod.weekly:
        return 'Weekly';
      case ReportPeriod.monthly:
        return 'Monthly';
      case ReportPeriod.yearly:
        return 'Yearly';
    }
  }

  String get unit {
    switch (this) {
      case ReportPeriod.weekly:
        return 'week';
      case ReportPeriod.monthly:
        return 'month';
      case ReportPeriod.yearly:
        return 'year';
    }
  }
}

/// Half-open range: [start, end).
class DateRange {
  const DateRange(this.start, this.end);

  final DateTime start;
  final DateTime end;

  bool contains(DateTime d) => !d.isBefore(start) && d.isBefore(end);
}

class CategorySlice {
  const CategorySlice(this.category, this.amount, this.percent);

  final Category category;
  final double amount;
  final double percent;
}

class PeriodBucket {
  const PeriodBucket(this.label, this.income, this.expense);

  final String label;
  final double income;
  final double expense;
}

class BudgetStatus {
  const BudgetStatus(this.category, this.limit, this.spent);

  final Category category;
  final double limit;
  final double spent;

  bool get hasLimit => limit > 0;
  double get remaining => limit - spent;
  bool get isOver => hasLimit && spent > limit;
  double get progress =>
      hasLimit ? (spent / limit).clamp(0.0, 1.0).toDouble() : 0.0;
}

class Analytics {
  const Analytics._();

  static const List<String> _weekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
  ];
  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  // -------------------------------------------------------------------- ranges

  static DateRange monthRange(DateTime any) =>
      DateRange(DateTime(any.year, any.month), DateTime(any.year, any.month + 1));

  static DateRange periodRange(ReportPeriod period, DateTime now) {
    switch (period) {
      case ReportPeriod.weekly:
        final start = DateTime(now.year, now.month, now.day - (now.weekday - 1));
        return DateRange(start, DateTime(start.year, start.month, start.day + 7));
      case ReportPeriod.monthly:
        return monthRange(now);
      case ReportPeriod.yearly:
        return DateRange(DateTime(now.year), DateTime(now.year + 1));
    }
  }

  static DateRange previousRange(ReportPeriod period, DateRange current) {
    final s = current.start;
    switch (period) {
      case ReportPeriod.weekly:
        return DateRange(DateTime(s.year, s.month, s.day - 7), s);
      case ReportPeriod.monthly:
        return monthRange(DateTime(s.year, s.month - 1));
      case ReportPeriod.yearly:
        return DateRange(DateTime(s.year - 1), DateTime(s.year));
    }
  }

  // ------------------------------------------------------------------- totals

  static List<MoneyTransaction> inRange(
      List<MoneyTransaction> all, DateRange range) {
    return all.where((t) => range.contains(t.date)).toList();
  }

  static double total(Iterable<MoneyTransaction> txs, TxType type) {
    var sum = 0.0;
    for (final t in txs) {
      if (t.type == type) sum += t.amount;
    }
    return sum;
  }

  static double balance(Iterable<MoneyTransaction> txs) =>
      total(txs, TxType.income) - total(txs, TxType.expense);

  /// Percentage change from [previous] to [current]; null when there is no baseline.
  static double? percentChange(double current, double previous) {
    if (previous <= 0) return null;
    return (current - previous) / previous * 100;
  }

  // ---------------------------------------------------------------- breakdown

  static List<CategorySlice> breakdown(
    Iterable<MoneyTransaction> txs,
    Map<int, Category> categories, {
    TxType type = TxType.expense,
  }) {
    final sums = <int, double>{};
    for (final t in txs) {
      if (t.type != type) continue;
      sums[t.categoryId] = (sums[t.categoryId] ?? 0) + t.amount;
    }
    final grand = sums.values.fold<double>(0, (a, b) => a + b);
    if (grand <= 0) return const [];

    final slices = <CategorySlice>[];
    sums.forEach((id, amount) {
      final category = categories[id];
      if (category != null) {
        slices.add(CategorySlice(category, amount, amount / grand * 100));
      }
    });
    slices.sort((a, b) => b.amount.compareTo(a.amount));
    return slices;
  }

  // ------------------------------------------------------------------ buckets

  static List<PeriodBucket> buckets(
    List<MoneyTransaction> txs,
    ReportPeriod period,
    DateRange range,
  ) {
    late final List<String> labels;
    late final int Function(DateTime) indexOf;

    switch (period) {
      case ReportPeriod.weekly:
        labels = _weekdays;
        indexOf = (d) => d.weekday - 1;
        break;
      case ReportPeriod.monthly:
        final days = DateTime(range.start.year, range.start.month + 1, 0).day;
        final weeks = (days + 6) ~/ 7;
        labels = [for (var i = 1; i <= weeks; i++) 'W$i'];
        indexOf = (d) => (d.day - 1) ~/ 7;
        break;
      case ReportPeriod.yearly:
        labels = _months;
        indexOf = (d) => d.month - 1;
        break;
    }

    final income = List<double>.filled(labels.length, 0);
    final expense = List<double>.filled(labels.length, 0);
    for (final t in txs) {
      if (!range.contains(t.date)) continue;
      final i = indexOf(t.date);
      if (i < 0 || i >= labels.length) continue;
      if (t.type == TxType.income) {
        income[i] += t.amount;
      } else {
        expense[i] += t.amount;
      }
    }
    return [
      for (var i = 0; i < labels.length; i++)
        PeriodBucket(labels[i], income[i], expense[i]),
    ];
  }

  // ------------------------------------------------------------------ budgets

  static List<BudgetStatus> budgetStatuses(
    List<Category> categories,
    List<MoneyTransaction> monthTxs,
  ) {
    final spent = <int, double>{};
    for (final t in monthTxs) {
      if (t.type == TxType.expense) {
        spent[t.categoryId] = (spent[t.categoryId] ?? 0) + t.amount;
      }
    }
    return [
      for (final c in categories)
        if (c.type == TxType.expense && c.id != null)
          BudgetStatus(c, c.budgetLimit, spent[c.id] ?? 0),
    ];
  }

  /// The overall monthly budget if set, otherwise the sum of category limits.
  static double totalBudget(double overall, List<BudgetStatus> statuses) {
    if (overall > 0) return overall;
    return statuses.fold<double>(0, (sum, s) => sum + s.limit);
  }

  // ------------------------------------------------------------------- filter

  static List<MoneyTransaction> filter(
    List<MoneyTransaction> txs, {
    required Map<int, Category> categories,
    String query = '',
    TxType? type,
    int? categoryId,
  }) {
    final q = query.trim().toLowerCase();
    return txs.where((t) {
      if (type != null && t.type != type) return false;
      if (categoryId != null && t.categoryId != categoryId) return false;
      if (q.isEmpty) return true;
      final categoryName = categories[t.categoryId]?.name.toLowerCase() ?? '';
      return t.title.toLowerCase().contains(q) ||
          t.note.toLowerCase().contains(q) ||
          categoryName.contains(q);
    }).toList();
  }
}
