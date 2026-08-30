import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/transaction_record.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';

/// Pure display screen for a list of transactions (income and/or expense)
/// for some period. Takes the already-filtered list from the caller.
class TransactionsListScreen extends StatelessWidget {
  final String periodLabel;
  final List<TransactionRecord> transactions;

  const TransactionsListScreen({
    super.key,
    required this.periodLabel,
    required this.transactions,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Transactions for $periodLabel'),
        backgroundColor: AppTheme.accentColor,
        foregroundColor: Colors.white,
      ),
      body: transactions.isEmpty
          ? _buildEmptyState(context)
          : ListView.builder(
              padding: EdgeInsets.all(Responsive.padding(context)),
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final transaction = transactions[index];
                final color =
                    transaction.isIncome ? AppTheme.accentColor : AppTheme.errorColor;
                return Card(
                  margin: EdgeInsets.only(bottom: Responsive.spacing(context)),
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
                                transaction.category[0],
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            SizedBox(width: Responsive.spacing(context)),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    transaction.description,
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
                );
              },
            ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long,
            size: Responsive.iconSize(context) * 2,
            color: AppTheme.accentColor,
          ),
          SizedBox(height: Responsive.spacing(context)),
          Text(
            'No transactions for $periodLabel',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SizedBox(height: Responsive.smallSpacing(context)),
          Text(
            'Add some transactions to see them here',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}
