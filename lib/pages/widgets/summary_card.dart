import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../providers/finance_provider.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Displays the current month's summary (income, expenses, net savings).
class SummaryCard extends StatelessWidget {
  final FinanceProvider provider;
  const SummaryCard({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          children: [
            Text(
              'Monthly Summary',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            SizedBox(height: Responsive.smallSpacing(context)),
            _SummaryRow(
                label: 'Income (This Month)',
                amount: provider.totalIncomeThisMonth),
            _SummaryRow(
                label: 'Total Expenses',
                amount: provider.totalExpensesThisMonth,
                isNegative: true),
            const Divider(),
            _SummaryRow(
              label: 'Net Savings',
              amount: provider.netSavingsThisMonth,
              isNegative: provider.netSavingsThisMonth < 0,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final double amount;
  final bool isNegative;
  const _SummaryRow(
      {required this.label, required this.amount, this.isNegative = false});

  @override
  Widget build(BuildContext context) {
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
                  color:
                      isNegative ? AppTheme.errorColor : AppTheme.accentColor,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }
}
