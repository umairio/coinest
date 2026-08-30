import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/period_summary.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Shows income/expenses/net-savings deltas vs. a previous equivalent period.
class ComparisonCard extends StatelessWidget {
  final PeriodComparison comparison;
  const ComparisonCard({super.key, required this.comparison});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('vs ${comparison.previous.label}', style: Theme.of(context).textTheme.titleMedium),
            SizedBox(height: Responsive.smallSpacing(context)),
            _deltaRow(
              context,
              'Income',
              comparison.current.income,
              comparison.incomeDelta,
              comparison.incomePercentChange,
              higherIsGood: true,
            ),
            _deltaRow(
              context,
              'Expenses',
              comparison.current.expenses,
              comparison.expensesDelta,
              comparison.expensesPercentChange,
              higherIsGood: false,
            ),
            _deltaRow(
              context,
              'Net Savings',
              comparison.current.netSavings,
              comparison.netSavingsDelta,
              comparison.netSavingsPercentChange,
              higherIsGood: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _deltaRow(
    BuildContext context,
    String label,
    double currentValue,
    double delta,
    double? percentChange, {
    required bool higherIsGood,
  }) {
    final isUp = delta > 0;
    final isFlat = delta == 0;
    final isGood = isFlat ? null : (isUp == higherIsGood);
    final color = isFlat ? AppTheme.textColor : (isGood! ? AppTheme.accentColor : AppTheme.errorColor);
    final icon = isFlat ? Icons.remove : (isUp ? Icons.arrow_upward : Icons.arrow_downward);
    final currency = NumberFormat.currency(symbol: 'Rs. ', locale: 'en_PK', decimalDigits: 0);

    return Padding(
      padding: EdgeInsets.symmetric(vertical: Responsive.smallSpacing(context)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyLarge),
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Text(
                '${currency.format(currentValue)}'
                '${percentChange != null ? ' (${(percentChange * 100).toStringAsFixed(0)}%)' : ''}',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
