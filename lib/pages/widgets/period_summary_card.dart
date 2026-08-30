import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/period_summary.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Generic income/expenses/net-savings summary for an arbitrary period.
/// Unlike SummaryCard (which is hardwired to the current month), this takes
/// an already-computed PeriodSummary so it works for any Reports period.
class PeriodSummaryCard extends StatelessWidget {
  final PeriodSummary summary;
  const PeriodSummaryCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: 'Rs. ', locale: 'en_PK', decimalDigits: 0);
    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          children: [
            Text(summary.label, style: Theme.of(context).textTheme.titleLarge),
            SizedBox(height: Responsive.smallSpacing(context)),
            _row(context, 'Income', summary.income, AppTheme.accentColor, currency),
            _row(context, 'Expenses', summary.expenses, AppTheme.errorColor, currency),
            const Divider(color: AppTheme.accentColor),
            _row(
              context,
              'Net Savings',
              summary.netSavings,
              summary.netSavings >= 0 ? AppTheme.accentColor : AppTheme.errorColor,
              currency,
            ),
            SizedBox(height: Responsive.smallSpacing(context)),
            Text(
              'Savings rate: ${(summary.savingsRate * 100).toStringAsFixed(1)}%',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, double amount, Color color, NumberFormat currency) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: Responsive.smallSpacing(context)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyLarge),
          Text(
            currency.format(amount),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }
}
