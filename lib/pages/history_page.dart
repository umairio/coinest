import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/period_summary.dart';
import '../models/transaction_record.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import 'add_transaction_page.dart';
import 'transactions_list_screen.dart';
import 'widgets/transaction_tile.dart';

enum _HistoryView { all, monthly }

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  /// null = show both income and expense.
  TransactionType? _filter;
  _HistoryView _view = _HistoryView.all;

  @override
  Widget build(BuildContext context) {
    return Consumer<FinanceProvider>(
      builder: (context, provider, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: Responsive.padding(context),
                vertical: Responsive.smallSpacing(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SegmentedButton<_HistoryView>(
                    segments: const [
                      ButtonSegment(value: _HistoryView.all, label: Text('All')),
                      ButtonSegment(
                          value: _HistoryView.monthly, label: Text('Monthly')),
                    ],
                    selected: {_view},
                    onSelectionChanged: (selection) =>
                        setState(() => _view = selection.first),
                  ),
                  SizedBox(height: Responsive.smallSpacing(context)),
                  _buildFilterChips(context),
                ],
              ),
            ),
            Expanded(
              child: _view == _HistoryView.all
                  ? _buildAllTransactions(context, provider)
                  : _buildMonthlyView(context, provider),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAllTransactions(BuildContext context, FinanceProvider provider) {
    final transactions = _filter == null
        ? provider.allTransactions
        : provider.allTransactions.where((t) => t.type == _filter).toList();

    if (transactions.isEmpty) return _buildEmptyState(context);

    return ListView.builder(
      padding: EdgeInsets.all(Responsive.padding(context)),
      itemCount: transactions.length,
      itemBuilder: (context, index) {
        final transaction = transactions[index];
        return TransactionTile(
          transaction: transaction,
          onTap: () => _editTransaction(context, transaction),
        );
      },
    );
  }

  Future<void> _editTransaction(
      BuildContext context, TransactionRecord transaction) async {
    await Navigator.of(context).push<TransactionEditResult>(
      MaterialPageRoute(
        builder: (context) => AddTransactionPage(existingTransaction: transaction),
      ),
    );
  }

  Widget _buildMonthlyView(BuildContext context, FinanceProvider provider) {
    final monthlyHistory = provider.getMonthlyHistory();
    if (monthlyHistory.isEmpty) return _buildEmptyState(context);
    return ListView.builder(
      padding: EdgeInsets.symmetric(horizontal: Responsive.padding(context)),
      itemCount: monthlyHistory.length,
      itemBuilder: (context, index) {
        return _buildMonthCard(context, monthlyHistory[index]);
      },
    );
  }

  Widget _buildFilterChips(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: Responsive.smallSpacing(context),
      children: [
        ChoiceChip(
          label: const Text('All'),
          selected: _filter == null,
          onSelected: (_) => setState(() => _filter = null),
        ),
        ChoiceChip(
          label: const Text('Expense'),
          selected: _filter == TransactionType.expense,
          onSelected: (_) => setState(() => _filter = TransactionType.expense),
        ),
        ChoiceChip(
          label: const Text('Income'),
          selected: _filter == TransactionType.income,
          onSelected: (_) => setState(() => _filter = TransactionType.income),
        ),
      ],
    );
  }

  Widget _buildMonthCard(BuildContext context, PeriodSummary data) {
    final filteredTransactions = _filter == null
        ? data.transactions
        : data.transactions.where((t) => t.type == _filter).toList();
    final categoryTotals = _filter == TransactionType.income
        ? data.incomeCategoryTotals
        : data.expenseCategoryTotals;

    return Card(
      margin: EdgeInsets.only(bottom: Responsive.spacing(context)),
      child: ExpansionTile(
        title: Text(
          data.label,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        children: [
          Padding(
            padding: EdgeInsets.all(Responsive.padding(context)),
            child: Column(
              children: [
                _buildSummaryRow(context, 'Income', data.income, isIncome: true),
                _buildSummaryRow(context, 'Total Expenses', data.expenses, isExpense: true),
                const Divider(color: AppTheme.accentColor),
                _buildSummaryRow(context, 'Net Savings', data.netSavings, isRemaining: true),
                SizedBox(height: Responsive.spacing(context)),
                _buildCategoryBreakdown(
                  context,
                  _filter == TransactionType.income ? 'Income Categories' : 'Expense Categories',
                  categoryTotals,
                ),
                SizedBox(height: Responsive.spacing(context)),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => TransactionsListScreen(
                            periodLabel: data.label,
                            transactions: filteredTransactions,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.list_alt),
                    label: const Text('View All Transactions'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentColor,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(
                        vertical: Responsive.padding(context),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    BuildContext context,
    String label,
    double amount, {
    bool isIncome = false,
    bool isExpense = false,
    bool isRemaining = false,
  }) {
    Color amountColor = AppTheme.textColor;
    if (isIncome) amountColor = AppTheme.accentColor;
    if (isExpense) amountColor = AppTheme.errorColor;
    if (isRemaining) {
      amountColor = amount >= 0 ? AppTheme.accentColor : AppTheme.errorColor;
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: Responsive.smallSpacing(context)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          Text(
            NumberFormat.currency(
              symbol: 'Rs. ',
              locale: 'en_PK',
              decimalDigits: 0,
            ).format(amount),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: amountColor,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBreakdown(
    BuildContext context,
    String title,
    Map<String, double> categoryTotals,
  ) {
    if (categoryTotals.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        SizedBox(height: Responsive.smallSpacing(context)),
        ...categoryTotals.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  entry.key,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  NumberFormat.currency(
                    symbol: 'Rs. ',
                    locale: 'en_PK',
                    decimalDigits: 0,
                  ).format(entry.value),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.accentColor,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: Responsive.iconSize(context) * 2,
            color: AppTheme.accentColor,
          ),
          SizedBox(height: Responsive.spacing(context)),
          Text(
            'No historical data available',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SizedBox(height: Responsive.smallSpacing(context)),
          Text(
            'Start adding transactions to see your history',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}
