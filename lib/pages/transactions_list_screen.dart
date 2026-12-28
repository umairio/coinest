import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/finance_provider.dart';

import '../models/transaction_record.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import 'add_transaction_page.dart';
import 'widgets/transaction_tile.dart';

enum _SortOption {
  dateNewest('Date (newest)'),
  dateOldest('Date (oldest)'),
  amountHighest('Amount (highest)'),
  amountLowest('Amount (lowest)'),
  descriptionAZ('Description (A-Z)'),
  descriptionZA('Description (Z-A)');

  final String label;
  const _SortOption(this.label);
}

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
  _SortOption _sort = _SortOption.dateNewest;

  void _applySort() {
    switch (_sort) {
      case _SortOption.dateNewest:
        _transactions.sort((a, b) => b.date.compareTo(a.date));
        break;
      case _SortOption.dateOldest:
        _transactions.sort((a, b) => a.date.compareTo(b.date));
        break;
      case _SortOption.amountHighest:
        _transactions.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case _SortOption.amountLowest:
        _transactions.sort((a, b) => a.amount.compareTo(b.amount));
        break;
      case _SortOption.descriptionAZ:
        _transactions.sort((a, b) => _displayText(a)
            .toLowerCase()
            .compareTo(_displayText(b).toLowerCase()));
        break;
      case _SortOption.descriptionZA:
        _transactions.sort((a, b) => _displayText(b)
            .toLowerCase()
            .compareTo(_displayText(a).toLowerCase()));
        break;
    }
  }

  String _displayText(TransactionRecord t) =>
      t.description.isEmpty ? t.category : t.description;

  void _setSort(_SortOption sort) {
    setState(() => _sort = sort);
  }

  /// What this screen lists: what it was opened with, and any parts split
  /// off since.
  late final List<String> _ids = [for (final t in widget.transactions) t.id];

  Future<void> _editTransaction(TransactionRecord transaction) async {
    final result = await Navigator.of(context).push<TransactionEditResult>(
      MaterialPageRoute(
        builder: (context) =>
            AddTransactionPage(existingTransaction: transaction),
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _ids.addAll(result.addedIds));
  }

  @override
  Widget build(BuildContext context) {
    final current = {
      for (final t in context.watch<FinanceProvider>().allTransactions) t.id: t
    };
    _transactions = [
      for (final id in _ids)
        if (current[id] case final now?) now,
    ];
    _applySort();
    return Scaffold(
      appBar: AppBar(
        title: Text('Transactions for ${widget.periodLabel}'),
        backgroundColor: AppTheme.accentColor,
        foregroundColor: AppTheme.primaryColor,
        actions: [
          PopupMenuButton<_SortOption>(
            icon: const Icon(Icons.sort),
            tooltip: 'Sort',
            onSelected: _setSort,
            itemBuilder: (context) => _SortOption.values
                .map((option) => PopupMenuItem(
                      value: option,
                      child: Row(
                        children: [
                          if (option == _sort)
                            Icon(Icons.check,
                                size: 18, color: AppTheme.accentColor)
                          else
                            const SizedBox(width: 18),
                          const SizedBox(width: 8),
                          Text(option.label),
                        ],
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
      body: _transactions.isEmpty
          ? _buildEmptyState(context)
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: EdgeInsets.symmetric(
                        vertical: Responsive.smallSpacing(context)),
                    itemCount: _transactions.length,
                    separatorBuilder: (context, index) =>
                        const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final transaction = _transactions[index];
                      return TransactionTile(
                        transaction: transaction,
                        onTap: () => _editTransaction(transaction),
                      );
                    },
                  ),
                ),
                _buildTotalBar(context),
              ],
            ),
    );
  }

  Widget _buildTotalBar(BuildContext context) {
    final total = _transactions.fold<double>(
      0,
      (sum, t) => sum + (t.isIncome ? t.amount : -t.amount),
    );
    final color = total >= 0 ? AppTheme.incomeColor : AppTheme.errorColor;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        Responsive.padding(context),
        Responsive.smallSpacing(context),
        Responsive.padding(context),
        Responsive.smallSpacing(context) +
            MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppTheme.secondaryColor,
        boxShadow: const [
          BoxShadow(
              color: Colors.black26, blurRadius: 8, offset: Offset(0, -2)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '${_transactions.length} transaction${_transactions.length == 1 ? '' : 's'}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          Text(
            'Total: ${NumberFormat.currency(symbol: 'Rs. ', locale: 'en_PK', decimalDigits: 0).format(total)}',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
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
