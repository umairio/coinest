import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/transaction_record.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// A single transaction row (avatar, description, amount, category/date),
/// tappable to edit. Shared between the flat "All" history list and the
/// per-period transactions screen.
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
    return Card(
      margin: EdgeInsets.only(bottom: Responsive.spacing(context)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(Responsive.padding(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: MediaQuery.of(context).size.width * 0.04,
                    backgroundColor: color,
                    child: Text(
                      transaction.category.isNotEmpty
                          ? transaction.category[0]
                          : '?',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                  SizedBox(width: Responsive.spacing(context)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          transaction.description.isEmpty
                              ? transaction.category
                              : transaction.description,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          DateFormat('dd MMM yyyy').format(transaction.date),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    transaction.signedFormattedAmount,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: AppTheme.textColor.withValues(alpha: 0.4),
                  ),
                ],
              ),
              SizedBox(height: Responsive.smallSpacing(context)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Category: ${transaction.category}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  Text(
                    'Date: ${DateFormat('dd/MM/yyyy').format(transaction.date)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
