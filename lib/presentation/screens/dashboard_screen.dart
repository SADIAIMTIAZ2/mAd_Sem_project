import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../domain/analytics.dart';
import '../state/finance_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/budget_bar.dart';
import '../widgets/category_charts.dart';
import '../widgets/empty_state.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onSeeAll});

  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<FinanceController>();
    final scheme = Theme.of(context).colorScheme;
    final symbol = c.currencySymbol;

    final total = c.totalBudget;
    final spent = c.monthExpense;
    final remaining = total - spent;
    final progress = c.budgetProgress;
    final slices = Analytics.breakdown(c.monthTransactions, c.categoryMap);
    final recent = c.transactions.take(5).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          children: [
            const Text(
              'Your Monthly Budget',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Track how your spending is pacing this month.',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: c.recentMonths.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final month = c.recentMonths[i];
                  final selected = month.year == c.selectedMonth.year &&
                      month.month == c.selectedMonth.month;
                  return ChoiceChip(
                    label: Text(Fmt.monthShort(month)),
                    selected: selected,
                    onSelected: (_) => c.selectMonth(month),
                  );
                },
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
                      Text('Total Budget',
                          style: TextStyle(color: scheme.onSurfaceVariant)),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.account_balance_wallet,
                            color: AppColors.warning, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Fmt.money(total, symbol),
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _StatTile(
                          label: 'Spent',
                          value: Fmt.money(spent, symbol),
                          color: const Color(0xFFEF7B45),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatTile(
                          label: remaining < 0 ? 'Over by' : 'Remaining',
                          value: Fmt.money(remaining.abs(), symbol),
                          color: remaining < 0
                              ? AppColors.expense
                              : const Color(0xFF2E9D5B),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (total > 0) ...[
                    BudgetBar(
                      value: progress,
                      height: 10,
                      color: BudgetBar.colorFor(spent / total),
                    ),
                    const SizedBox(height: 6),
                    Center(
                      child: Text(
                        '${(spent / total * 100).round()}% of budget spent',
                        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ] else
                    Text(
                      'No budget set for this month. Set one in the Budgets tab.',
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MiniSummary(
                    label: 'Income',
                    value: Fmt.money(c.monthIncome, symbol, decimals: false),
                    color: AppColors.income,
                    icon: Icons.arrow_upward,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MiniSummary(
                    label: 'Expenses',
                    value: Fmt.money(spent, symbol, decimals: false),
                    color: AppColors.expense,
                    icon: Icons.arrow_downward,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const Text('Category Breakdown',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            AppCard(
              child: slices.isEmpty
                  ? const EmptyState(
                      icon: Icons.pie_chart_outline,
                      message: 'No expenses recorded for this month yet.',
                    )
                  : Row(
                      children: [
                        CategoryPie(slices: slices, size: 130),
                        const SizedBox(width: 18),
                        Expanded(child: CategoryLegend(slices: slices)),
                      ],
                    ),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Recent Transactions',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                TextButton(onPressed: onSeeAll, child: const Text('See all')),
              ],
            ),
            if (recent.isEmpty)
              const AppCard(
                child: EmptyState(
                  icon: Icons.receipt_long_outlined,
                  message: 'No transactions yet. Tap + to add your first one.',
                ),
              )
            else
              for (final t in recent)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TransactionTile(
                    transaction: t,
                    category: c.categoryMap[t.categoryId],
                    symbol: symbol,
                    onTap: () => AddTransactionScreen.open(context, existing: t),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniSummary extends StatelessWidget {
  const _MiniSummary({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
