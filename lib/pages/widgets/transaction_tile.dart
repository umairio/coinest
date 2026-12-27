import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/transaction_record.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// A transaction row in columns: date, category, description, amount. Shared
/// by the home screen, History and the per-period transactions screen.
class TransactionTile extends StatelessWidget {
  const TransactionTile(
      {super.key, required this.transaction, required this.onTap});

  final TransactionRecord transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final color = t.isIncome ? AppTheme.incomeColor : AppTheme.errorColor;
    final text = Theme.of(context).textTheme;
    final amount =
        NumberFormat.decimalPatternDigits(locale: 'en_PK', decimalDigits: 0)
            .format(t.amount);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
            horizontal: Responsive.padding(context), vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              child: Column(
                children: [
                  Text('${t.date.day}',
                      style: text.titleMedium?.copyWith(height: 1.2)),
                  Text(DateFormat('MMM yy').format(t.date),
                      maxLines: 1,
                      softWrap: false,
                      style: text.bodySmall?.copyWith(fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 84,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(t.category,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: AppTheme.textColor)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(t.description.isEmpty ? '-' : t.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium),
            ),
            const SizedBox(width: 10),
            Text('${t.isIncome ? '+' : '-'}$amount',
                style: text.titleSmall?.copyWith(color: color)),
          ],
        ),
      ),
    );
  }
}
