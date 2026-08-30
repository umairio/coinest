import 'package:flutter/material.dart';
import '../../models/transaction_record.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Displays a list of recent transactions (income and expense) or an empty
/// state if none.
class RecentTransactionsList extends StatelessWidget {
  final List<TransactionRecord> transactions;
  final Widget emptyState;
  const RecentTransactionsList(
      {super.key, required this.transactions, required this.emptyState});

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
              'Recent Transactions',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: transactions.length,
            itemBuilder: (context, index) {
              final transaction = transactions[index];
              final color = transaction.isIncome ? AppTheme.accentColor : AppTheme.errorColor;
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: color,
                  child: Text(
                    transaction.category[0],
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: Responsive.body(context),
                    ),
                  ),
                ),
                title: Text(
                  transaction.description,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                subtitle: Text(
                  transaction.formattedDate,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                trailing: Text(
                  transaction.signedFormattedAmount,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: color,
                        fontWeight: FontWeight.bold,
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
