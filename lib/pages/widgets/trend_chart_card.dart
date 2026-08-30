import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/period_summary.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Grouped income/expense bars across the sub-periods of a report range
/// (e.g. days within a month, months within a year).
class TrendChartCard extends StatelessWidget {
  final List<TrendPoint> trend;
  const TrendChartCard({super.key, required this.trend});

  @override
  Widget build(BuildContext context) {
    final maxVal = trend.fold(0.0, (max, t) {
      final m = t.income > t.expenses ? t.income : t.expenses;
      return m > max ? m : max;
    });

    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          children: [
            Text('Income vs Expenses Trend', style: Theme.of(context).textTheme.titleLarge),
            SizedBox(height: Responsive.spacing(context)),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _legendDot(AppTheme.accentColor, 'Income'),
                SizedBox(width: Responsive.spacing(context)),
                _legendDot(AppTheme.errorColor, 'Expenses'),
              ],
            ),
            SizedBox(height: Responsive.spacing2(context)),
            SizedBox(
              height: Responsive.getChartDimensions(context),
              child: trend.isEmpty
                  ? const SizedBox.shrink()
                  : BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: maxVal > 0 ? maxVal * 1.2 : 10,
                        barGroups: _buildGroups(),
                        borderData: FlBorderData(show: false),
                        gridData: const FlGridData(show: false),
                        titlesData: FlTitlesData(
                          show: true,
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 32,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index < 0 || index >= trend.length) {
                                  return const SizedBox.shrink();
                                }
                                final step = (trend.length / 8).ceil().clamp(1, trend.length);
                                if (index % step != 0) return const SizedBox.shrink();
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    trend[index].label,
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
                              getTitlesWidget: (value, meta) => Text(
                                value == 0 ? '' : value.toStringAsFixed(0),
                                style: TextStyle(
                                  color: AppTheme.textColor,
                                  fontSize: Responsive.small(context),
                                ),
                              ),
                            ),
                          ),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(color: AppTheme.textColor)),
      ],
    );
  }

  List<BarChartGroupData> _buildGroups() {
    return List.generate(trend.length, (i) {
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: trend[i].income,
            color: AppTheme.accentColor,
            width: 6,
            borderRadius: BorderRadius.circular(2),
          ),
          BarChartRodData(
            toY: trend[i].expenses,
            color: AppTheme.errorColor,
            width: 6,
            borderRadius: BorderRadius.circular(2),
          ),
        ],
      );
    });
  }
}
