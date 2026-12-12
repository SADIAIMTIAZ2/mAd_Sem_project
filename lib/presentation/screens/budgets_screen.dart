import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../domain/analytics.dart';
import '../state/finance_controller.dart';
import '../widgets/app_card.dart';
import '../widgets/budget_bar.dart';
import '../widgets/category_avatar.dart';
import '../widgets/dialogs.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  Future<void> _editTotal(BuildContext context, FinanceController c) async {
    final value = await amountDialog(
      context,
      title: 'Monthly budget',
      symbol: c.currencySymbol,
      initial: c.monthlyBudgetSetting,
      helper: 'Leave empty to use the sum of your category limits.',
    );
    if (value == null || !context.mounted) return;
    final error = await c.setMonthlyBudget(value);
    if (error != null && context.mounted) showMessage(context, error);
  }

  Future<void> _editCategory(
    BuildContext context,
    FinanceController c,
    BudgetStatus status,
  ) async {
    final id = status.category.id;
    if (id == null) return;
    final value = await amountDialog(
      context,
      title: '${status.category.name} limit',
      symbol: c.currencySymbol,
      initial: status.limit,
      helper: 'Monthly spending limit. Leave empty to remove it.',
    );
    if (value == null || !context.mounted) return;
    final error = await c.setCategoryBudget(id, value);
    if (error != null && context.mounted) showMessage(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<FinanceController>();
    final scheme = Theme.of(context).colorScheme;
    final symbol = c.currencySymbol;
    final total = c.totalBudget;
    final spent = c.monthExpense;
    final statuses = c.budgetStatuses;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Budgets',
                          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                      Text(Fmt.monthFull(c.selectedMonth),
                          style: TextStyle(color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Set monthly budget',
                  onPressed: () => _editTotal(context, c),
                  icon: const Icon(Icons.edit),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _TotalCard(
              total: total,
              spent: spent,
              symbol: symbol,
              onTap: () => _editTotal(context, c),
            ),
            const SizedBox(height: 14),
            for (final s in statuses)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  onTap: () => _editCategory(context, c, s),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CategoryAvatar(category: s.category, size: 40),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.category.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700, fontSize: 15)),
                                Text(
                                  s.hasLimit
                                      ? 'Budget Limit: ${Fmt.money(s.limit, symbol, decimals: false)}'
                                      : 'No limit set. Tap to set one',
                                  style: TextStyle(
                                      fontSize: 11, color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(Fmt.money(s.spent, symbol),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800, fontSize: 15)),
                              if (s.hasLimit)
                                Text(
                                  s.isOver
                                      ? 'Over by ${Fmt.money(-s.remaining, symbol)}'
                                      : 'Remaining: ${Fmt.money(s.remaining, symbol)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: s.isOver
                                        ? scheme.error
                                        : scheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                      if (s.hasLimit) ...[
                        const SizedBox(height: 10),
                        BudgetBar(
                          value: s.progress,
                          color: BudgetBar.colorFor(s.progress, over: s.isOver),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({
    required this.total,
    required this.spent,
    required this.symbol,
    required this.onTap,
  });

  final double total;
  final double spent;
  final String symbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const textColor = Colors.white;
    final progress = total > 0 ? (spent / total).clamp(0.0, 1.0).toDouble() : 0.0;
    return Material(
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF3AA37A), Color(0xFF2B6F9E)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            children: [
              const Text('Monthly Budget',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              Text(
                total > 0 ? Fmt.money(total, symbol) : 'Not set',
                style: const TextStyle(
                    color: textColor, fontSize: 32, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Spent: ${Fmt.money(spent, symbol)}',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 12),
              BudgetBar(
                value: progress,
                color: Colors.white,
                trackColor: Colors.white24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
