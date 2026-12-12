import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models/category.dart';
import '../../data/models/money_transaction.dart';
import 'app_card.dart';
import 'category_avatar.dart';

enum TransactionAction { edit, delete }

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.category,
    required this.symbol,
    this.onTap,
    this.onAction,
  });

  final MoneyTransaction transaction;
  final Category? category;
  final String symbol;
  final VoidCallback? onTap;
  final ValueChanged<TransactionAction>? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final amountColor =
        transaction.isIncome ? AppColors.income : AppColors.expense;
    final subtitle = transaction.note.isEmpty
        ? (category?.name ?? 'Uncategorised')
        : '${category?.name ?? 'Uncategorised'} · ${transaction.note}';

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      child: Row(
        children: [
          CategoryAvatar(category: category),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  Fmt.dateTime(transaction.date),
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: scheme.outline),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            Fmt.money(transaction.signedAmount, symbol, signed: true),
            style: TextStyle(
              color: amountColor,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          if (onAction != null)
            PopupMenuButton<TransactionAction>(
              icon: Icon(Icons.more_vert, color: scheme.outline),
              onSelected: onAction,
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: TransactionAction.edit,
                  child: Text('Edit'),
                ),
                PopupMenuItem(
                  value: TransactionAction.delete,
                  child: Text('Delete'),
                ),
              ],
            )
          else
            const SizedBox(width: 12),
        ],
      ),
    );
  }
}
