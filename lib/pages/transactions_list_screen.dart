import 'package:flutter/material.dart';

import '../models/transaction_record.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import 'add_transaction_page.dart';
import 'widgets/transaction_tile.dart';

/// Display screen for a list of transactions (income and/or expense) for
/// some period. Takes the already-filtered list from the caller; each
/// transaction is tappable to edit or delete it.
class TransactionsListScreen extends StatefulWidget {
  final String periodLabel;
  final List<TransactionRecord> transactions;

  const TransactionsListScreen({
    super.key,
    required this.periodLabel,
    required this.transactions,
  });

  @override
  State<TransactionsListScreen> createState() => _TransactionsListScreenState();
}

class _TransactionsListScreenState extends State<TransactionsListScreen> {
  late List<TransactionRecord> _transactions;

  @override
  void initState() {
    super.initState();
    _transactions = List.of(widget.transactions);
  }

  Future<void> _editTransaction(TransactionRecord transaction) async {
    final result = await Navigator.of(context).push<TransactionEditResult>(
      MaterialPageRoute(
        builder: (context) => AddTransactionPage(existingTransaction: transaction),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (result.updated == null) {
        _transactions.removeWhere((t) => t.id == result.transactionId);
      } else {
        final index = _transactions.indexWhere((t) => t.id == result.transactionId);
        if (index != -1) _transactions[index] = result.updated!;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Transactions for ${widget.periodLabel}'),
        backgroundColor: AppTheme.accentColor,
        foregroundColor: Colors.white,
      ),
      body: _transactions.isEmpty
          ? _buildEmptyState(context)
          : ListView.separated(
              padding: EdgeInsets.symmetric(vertical: Responsive.smallSpacing(context)),
              itemCount: _transactions.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final transaction = _transactions[index];
                return TransactionTile(
                  transaction: transaction,
                  onTap: () => _editTransaction(transaction),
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
            'No transactions for ${widget.periodLabel}',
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
