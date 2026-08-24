import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/expense_provider.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Displays the daily trend line chart for the current month.
class LineChartCard extends StatelessWidget {
  final ExpenseProvider provider;
  const LineChartCard({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          children: [
            Text(
              'Daily Trend (Current Month)',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            SizedBox(height: Responsive.spacing2(context)),
            SizedBox(
              height: Responsive.getChartDimensions(context),
              child: LineChart(
                LineChartData(
                  lineBarsData: [
                    LineChartBarData(
                      spots: _createLineSpots(provider),
                      isCurved: true,
                      color: AppTheme.accentColor,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.accentColor.withValues(alpha: 0.2),
                      ),
                    ),
                  ],
                  borderData: FlBorderData(show: false),
                  gridData: const FlGridData(show: false),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 22,
                        interval: 3,
                        getTitlesWidget: (value, meta) {
                          final day = value.toInt();
                          if (day == 31) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              value.toInt().toString(),
                              style: TextStyle(
                                color: AppTheme.textColor,
                                fontSize: Responsive.small(context),
                              ),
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

  List<FlSpot> _createLineSpots(ExpenseProvider provider) {
    final List<FlSpot> spots = [];
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    for (int i = 1; i <= daysInMonth; i++) {
      final day = DateTime(now.year, now.month, i);
      final dayExpenses = provider.expenses
          .where((expense) =>
              expense.date.year == day.year &&
              expense.date.month == day.month &&
              expense.date.day == day.day)
          .fold(0.0, (sum, expense) => sum + expense.amount);
      spots.add(FlSpot(i.toDouble(), dayExpenses));
    }
    return spots;
  }
}
