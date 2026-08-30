import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/period_summary.dart';
import '../../providers/finance_provider.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Displays the last 7 days expenses bar chart.
class BarChartCard extends StatelessWidget {
  final FinanceProvider provider;
  const BarChartCard({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final range = DateTimeRange(start: now.subtract(const Duration(days: 6)), end: now);
    final trend = provider.trendForRange(range, TrendGranularity.day);
    final maxExpense = trend.fold(0.0, (max, t) => t.expenses > max ? t.expenses : max);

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
                  maxY: maxExpense > 0 ? maxExpense * 1.2 : 10,
                  barGroups: _createBarGroups(context, trend),
                  borderData: FlBorderData(show: false),
                  gridData: const FlGridData(show: false),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= trend.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              trend[index].label.replaceFirst(' ', '\n'),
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

  List<BarChartGroupData> _createBarGroups(BuildContext context, List<TrendPoint> trend) {
    return List.generate(trend.length, (i) {
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: trend[i].expenses,
            color: AppTheme.accentColor,
            width: Responsive.isTablet(context) ? 20 : 12,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    });
  }
}
