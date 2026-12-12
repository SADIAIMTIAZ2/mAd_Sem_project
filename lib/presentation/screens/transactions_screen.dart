import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/money_transaction.dart';
import '../../data/models/tx_type.dart';
import '../../domain/analytics.dart';
import '../state/finance_controller.dart';
import '../widgets/dialogs.dart';
import '../widgets/empty_state.dart';
import '../widgets/transaction_tile.dart';
import 'add_transaction_screen.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final TextEditingController _search = TextEditingController();
  TxType? _type;
  int? _categoryId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFilterSheet(FinanceController c) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Filter by category',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All categories'),
                      selected: _categoryId == null,
                      onSelected: (_) {
                        setState(() => _categoryId = null);
                        Navigator.of(ctx).pop();
                      },
                    ),
                    for (final cat in c.categories)
                      ChoiceChip(
                        avatar: Icon(cat.icon, size: 18, color: cat.color),
                        label: Text(cat.name),
                        selected: _categoryId == cat.id,
                        selectedColor: scheme.primaryContainer,
                        onSelected: (_) {
                          setState(() => _categoryId = cat.id);
                          Navigator.of(ctx).pop();
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _delete(FinanceController c, MoneyTransaction t) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete transaction?',
      message: '"${t.title}" will be permanently removed.',
    );
    if (!ok || t.id == null || !mounted) return;
    final error = await c.deleteTransaction(t.id!);
    if (!mounted) return;
    if (error != null) {
      showMessage(context, error);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Transaction deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => c.saveTransaction(t.withoutId()),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<FinanceController>();
    final scheme = Theme.of(context).colorScheme;
    final filtered = Analytics.filter(
      c.transactions,
      categories: c.categoryMap,
      query: _search.text,
      type: _type,
      categoryId: _categoryId,
    );
    final filterActive = _categoryId != null;

    return Scaffold(
      appBar: AppBar(title: const Text('All Transactions')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search...',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () => setState(_search.clear),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filledTonal(
                    onPressed: () => _openFilterSheet(c),
                    isSelected: filterActive,
                    icon: Icon(Icons.tune, color: filterActive ? scheme.primary : null),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(
                children: [
                  _typeChip('All', null),
                  const SizedBox(width: 8),
                  _typeChip('Income', TxType.income),
                  const SizedBox(width: 8),
                  _typeChip('Expense', TxType.expense),
                ],
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off,
                      message: c.transactions.isEmpty
                          ? 'No transactions yet. Tap + to add one.'
                          : 'No transactions match your filters.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final t = filtered[i];
                        return TransactionTile(
                          transaction: t,
                          category: c.categoryMap[t.categoryId],
                          symbol: c.currencySymbol,
                          onTap: () => AddTransactionScreen.open(context, existing: t),
                          onAction: (action) {
                            if (action == TransactionAction.edit) {
                              AddTransactionScreen.open(context, existing: t);
                            } else {
                              _delete(c, t);
                            }
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typeChip(String label, TxType? value) {
    return ChoiceChip(
      label: Text(label),
      selected: _type == value,
      onSelected: (_) => setState(() => _type = value),
    );
  }
}
