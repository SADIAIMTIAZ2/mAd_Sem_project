import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models/tx_type.dart';
import '../../domain/analytics.dart';
import '../state/finance_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/category_charts.dart';
import '../widgets/empty_state.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportPeriod _period = ReportPeriod.monthly;

  String _rangeLabel(DateRange range) {
    switch (_period) {
      case ReportPeriod.weekly:
        final last = DateTime(range.end.year, range.end.month, range.end.day - 1);
        return '${Fmt.dayMonth(range.start)} - ${Fmt.dayMonth(last)}';
      case ReportPeriod.monthly:
        return Fmt.monthFull(range.start);
      case ReportPeriod.yearly:
        return DateFormat('yyyy').format(range.start);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<FinanceController>();
    final scheme = Theme.of(context).colorScheme;
    final symbol = c.currencySymbol;

    final range = Analytics.periodRange(_period, DateTime.now());
    final txs = Analytics.inRange(c.transactions, range);
    final previous = Analytics.inRange(
        c.transactions, Analytics.previousRange(_period, range));
    final slices = Analytics.breakdown(txs, c.categoryMap);
    final buckets = Analytics.buckets(txs, _period, range);

    final income = Analytics.total(txs, TxType.income);
    final expense = Analytics.total(txs, TxType.expense);
    final previousExpense = Analytics.total(previous, TxType.expense);
    final change = Analytics.percentChange(expense, previousExpense);

    String? statisticsHint;
    if (change != null) {
      final direction = change >= 0 ? 'more' : 'less';
      statisticsHint =
          'You spent ${change.abs().round()}% $direction than last ${_period.unit}';
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Report')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            SegmentedButton<ReportPeriod>(
              showSelectedIcon: false,
              segments: [
                for (final p in ReportPeriod.values)
                  ButtonSegment(value: p, label: Text(p.label)),
              ],
              selected: {_period},
              onSelectionChanged: (s) => setState(() => _period = s.first),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(_rangeLabel(range),
                  style: TextStyle(
                      color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _Figure(
                      label: 'Income',
                      value: Fmt.money(income, symbol, decimals: false),
                      color: AppColors.income),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Figure(
                      label: 'Expenses',
                      value: Fmt.money(expense, symbol, decimals: false),
                      color: AppColors.expense),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Figure(
                      label: 'Balance',
                      value: Fmt.money(income - expense, symbol, decimals: false),
                      color: scheme.primary),
                ),
              ],
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Spending By Category',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  if (slices.isNotEmpty)
                    Text(
                      'Your highest spending was on ${slices.first.category.name}',
                      style: TextStyle(fontSize: 12, color: scheme.primary),
                    ),
                  const SizedBox(height: 14),
                  if (slices.isEmpty)
                    const EmptyState(
                      icon: Icons.pie_chart_outline,
                      message: 'No expenses in this period.',
                    )
                  else
                    Row(
                      children: [
                        CategoryPie(slices: slices, size: 140),
                        const SizedBox(width: 18),
                        Expanded(child: CategoryLegend(slices: slices, maxItems: 8)),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Income vs Expenses',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const _LegendDot(color: AppColors.income, label: 'Income'),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          statisticsHint ?? 'Compared with the previous ${_period.unit}',
                          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                        ),
                      ),
                      const _LegendDot(color: AppColors.expense, label: 'Expenses'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (txs.isEmpty)
                    const EmptyState(
                      icon: Icons.bar_chart,
                      message: 'No transactions in this period.',
                    )
                  else
                    IncomeExpenseChart(buckets: buckets, symbol: symbol),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 15, color: color)),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}
