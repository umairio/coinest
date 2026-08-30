import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Detailed category-wise amount list for a period, replacing a pie chart
/// with exact figures - one section for expenses, one for income (if any).
class CategoryBreakdownCard extends StatelessWidget {
  final Map<String, double> expenseCategoryTotals;
  final Map<String, double> incomeCategoryTotals;

  const CategoryBreakdownCard({
    super.key,
    required this.expenseCategoryTotals,
    required this.incomeCategoryTotals,
  });

  @override
  Widget build(BuildContext context) {
    if (expenseCategoryTotals.isEmpty && incomeCategoryTotals.isEmpty) {
      return Card(
        child: Padding(
          padding: EdgeInsets.all(Responsive.padding(context)),
          child: Center(
            child: Text(
              'No transactions in this period',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Category Breakdown', style: Theme.of(context).textTheme.titleLarge),
            SizedBox(height: Responsive.spacing(context)),
            if (expenseCategoryTotals.isNotEmpty)
              _buildSection(context, 'Expenses', expenseCategoryTotals, AppTheme.errorColor),
            if (expenseCategoryTotals.isNotEmpty && incomeCategoryTotals.isNotEmpty)
              SizedBox(height: Responsive.spacing(context)),
            if (incomeCategoryTotals.isNotEmpty)
              _buildSection(context, 'Income', incomeCategoryTotals, AppTheme.accentColor),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context,
    String title,
    Map<String, double> categoryTotals,
    Color color,
  ) {
    final total = categoryTotals.values.fold(0.0, (sum, v) => sum + v);
    final sorted = categoryTotals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final currency = NumberFormat.currency(symbol: 'Rs. ', locale: 'en_PK', decimalDigits: 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        SizedBox(height: Responsive.smallSpacing(context)),
        ...sorted.map((entry) {
          final pct = total == 0 ? 0.0 : (entry.value / total) * 100;
          return Padding(
            padding: EdgeInsets.symmetric(vertical: Responsive.smallSpacing(context) / 2),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    entry.key,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                Text(
                  '${pct.toStringAsFixed(1)}%',
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: AppTheme.textColor.withValues(alpha: 0.6)),
                ),
                SizedBox(width: Responsive.smallSpacing(context)),
                SizedBox(
                  width: 100,
                  child: Text(
                    currency.format(entry.value),
                    textAlign: TextAlign.right,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ],
            ),
          );
        }),
        Padding(
          padding: EdgeInsets.only(top: Responsive.smallSpacing(context)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              Text(
                currency.format(total),
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: color,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
