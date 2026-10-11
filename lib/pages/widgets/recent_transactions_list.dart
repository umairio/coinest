import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/transaction_record.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Displays a list of recent transactions (income and expense) or an empty
/// state if none. Compact rows (category name, not a logo; short date since
/// these are always within the current month) instead of per-item cards.
class RecentTransactionsList extends StatelessWidget {
  final List<TransactionRecord> transactions;
  final Widget emptyState;
  final ValueChanged<TransactionRecord> onTransactionTap;
  const RecentTransactionsList(
      {super.key,
      required this.transactions,
      required this.emptyState,
      required this.onTransactionTap});

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return emptyState;
    }
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(Responsive.padding(context)),
            child: Text(
              'Transactions • ${DateFormat('MMMM yy').format(DateTime.now())}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: transactions.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final transaction = transactions[index];
              final color = transaction.isIncome
                  ? AppTheme.accentColor
                  : AppTheme.errorColor;
              return InkWell(
                onTap: () => onTransactionTap(transaction),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: Responsive.padding(context),
                    vertical: Responsive.smallSpacing(context),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: Responsive.width(context) * 0.12,
                        child: Text(
                          DateFormat('d MMM').format(transaction.date),
                          style: Theme.of(context).textTheme.bodySmall,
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
                          transaction.description.isEmpty
                              ? '-'
                              : transaction.description,
                          style: Theme.of(context).textTheme.bodyMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: Responsive.smallSpacing(context)),
                      Text(
                        transaction.signedFormattedAmount,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: color,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.chevron_right_rounded,
                          size: 18, color: AppTheme.mutedTextColor),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
