import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/expense_provider.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Displays the last 7 days expenses bar chart.
class BarChartCard extends StatelessWidget {
  final ExpenseProvider provider;
  const BarChartCard({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          children: [
            Text(
              'Last 7 Days Expenses',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            SizedBox(height: Responsive.spacing2(context)),
            SizedBox(
              height: Responsive.getChartDimensions(context),
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: provider.expenses.fold(
                          0.0,
                          (max, expense) =>
                              expense.amount > max ? expense.amount : max) *
                      1.2,
                  barGroups: _createBarGroups(context, provider),
                  borderData: FlBorderData(show: false),
                  gridData: const FlGridData(show: false),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          final date = DateTime.now()
                              .subtract(Duration(days: (6 - value).toInt()));
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              '${date.day.toString().padLeft(2, '0')}\n${_monthShort(date.month)}',
                              style: TextStyle(
                                color: AppTheme.textColor,
                                fontSize: Responsive.small(context),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 50,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value == 0 ? '' : value.toStringAsFixed(0),
                            style: TextStyle(
                              color: AppTheme.textColor,
                              fontSize: Responsive.small(context),
                            ),
                          );
                        },
                      ),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<BarChartGroupData> _createBarGroups(
      BuildContext context, ExpenseProvider provider) {
    final List<BarChartGroupData> barGroups = [];
    final now = DateTime.now();
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final dayExpenses = provider.expenses
          .where((expense) =>
              expense.date.year == date.year &&
              expense.date.month == date.month &&
              expense.date.day == date.day)
          .fold(0.0, (sum, expense) => sum + expense.amount);
      barGroups.add(
        BarChartGroupData(
          x: 6 - i,
          barRods: [
            BarChartRodData(
              toY: dayExpenses,
              color: AppTheme.accentColor,
              width: Responsive.isTablet(context) ? 20 : 12,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
      );
    }
    return barGroups;
  }

  String _monthShort(int month) {
    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return months[month];
  }
}
