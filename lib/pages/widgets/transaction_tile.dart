import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/transaction_record.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// A single transaction row: date, category, description, amount - in that
/// order, left to right. Compact, no category-letter avatar, date shown
/// once. Shared between the flat "All" history list and the per-period
/// transactions screen.
class TransactionTile extends StatelessWidget {
  final TransactionRecord transaction;
  final VoidCallback onTap;

  const TransactionTile({
    super.key,
    required this.transaction,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        transaction.isIncome ? AppTheme.accentColor : AppTheme.errorColor;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: Responsive.padding(context),
          vertical: Responsive.smallSpacing(context),
        ),
        child: Row(
          children: [
            SizedBox(
              width: Responsive.width(context) * 0.14,
              child: Text(
                DateFormat('d MMM yy').format(transaction.date),
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: Responsive.smallSpacing(context)),
            SizedBox(
              width: Responsive.width(context) * 0.2,
              child: Text(
                transaction.category,
                style: Theme.of(context).textTheme.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: Responsive.smallSpacing(context)),
            Expanded(
              child: Text(
                transaction.description.isEmpty ? '-' : transaction.description,
                style: Theme.of(context).textTheme.bodyMedium,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(width: Responsive.smallSpacing(context)),
            Flexible(
              fit: FlexFit.tight,
              child: Text(
                transaction.signedFormattedAmount,
                textAlign: TextAlign.end,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(
              Icons.chevron_right,
              size: 20,
              color: AppTheme.textColor.withValues(alpha: 0.4),
            ),
          ],
        ),
      ),
    );
  }
}
