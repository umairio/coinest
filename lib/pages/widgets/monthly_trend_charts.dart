import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/monthly_trend_point.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

String _shortMoney(double n) {
  final v = n.abs();
  if (v >= 100000) return '${(n / 100000).toStringAsFixed(1)}L';
  if (v >= 1000) return '${(n / 1000).toStringAsFixed(0)}k';
  return n.toStringAsFixed(0);
}

/// Bottom-axis month labels: shows every label when there are few enough
/// months to fit, otherwise thins them out so they don't overlap.
double _labelInterval(int count) {
  if (count <= 6) return 1;
  if (count <= 12) return 2;
  if (count <= 24) return 3;
  return (count / 8).ceilToDouble();
}

/// Bar chart of each month's net savings (income - expenses), colored by
/// sign, for the Quarterly/Yearly/All-Time reports.
class SavingsTrendCard extends StatelessWidget {
  final List<MonthlyTrendPoint> points;

  const SavingsTrendCard({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return Card(
        child: Padding(
          padding: EdgeInsets.all(Responsive.padding(context)),
          child: Center(
            child: Text(
              'Need at least 2 months of data to show a savings trend',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
      );
    }

    final maxAbs = points.map((p) => p.netSavings.abs()).reduce((a, b) => a > b ? a : b);
    final interval = _labelInterval(points.length);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Monthly Net Savings', style: Theme.of(context).textTheme.titleLarge),
            SizedBox(height: Responsive.spacing2(context)),
            SizedBox(
              height: Responsive.getChartDimensions(context),
              child: BarChart(
                BarChartData(
                  maxY: maxAbs == 0 ? 1 : maxAbs * 1.2,
                  minY: maxAbs == 0 ? -1 : -maxAbs * 1.2,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        final p = points[group.x.toInt()];
                        return BarTooltipItem(
                          '${p.label}\nRs ${p.netSavings.toStringAsFixed(0)}',
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 44,
                        getTitlesWidget: (value, meta) => Text(
                          _shortMoney(value),
                          style: TextStyle(fontSize: Responsive.small(context), color: AppTheme.textColor),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        interval: interval,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i < 0 || i >= points.length) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              points[i].label,
                              style: TextStyle(fontSize: Responsive.small(context), color: AppTheme.textColor),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  gridData: _sharedGridData(),
                  borderData: FlBorderData(show: false),
                  barGroups: [
                    for (var i = 0; i < points.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: points[i].netSavings,
                            color: points[i].netSavings >= 0 ? AppTheme.accentColor : AppTheme.errorColor,
                            width: Responsive.isTablet(context) ? 18 : 10,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Line chart of the running cumulative balance (all-time net worth as of
/// each month's end), for the Quarterly/Yearly/All-Time reports.
class BalanceTrendCard extends StatelessWidget {
  final List<MonthlyTrendPoint> points;

  const BalanceTrendCard({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return Card(
        child: Padding(
          padding: EdgeInsets.all(Responsive.padding(context)),
          child: Center(
            child: Text(
              'Need at least 2 months of data to show a balance trend',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
      );
    }

    final values = points.map((p) => p.cumulativeBalance).toList();
    final minY = values.reduce((a, b) => a < b ? a : b);
    final maxY = values.reduce((a, b) => a > b ? a : b);
    final pad = (maxY - minY).abs() * 0.15;
    final interval = _labelInterval(points.length);

    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Net Worth Over Time', style: Theme.of(context).textTheme.titleLarge),
            SizedBox(height: Responsive.spacing2(context)),
            SizedBox(
              height: Responsive.getChartDimensions(context),
              child: LineChart(
                LineChartData(
                  minY: minY - (pad == 0 ? 1 : pad),
                  maxY: maxY + (pad == 0 ? 1 : pad),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (spots) => spots.map((s) {
                        final p = points[s.x.toInt()];
                        return LineTooltipItem(
                          '${p.label}\nRs ${p.cumulativeBalance.toStringAsFixed(0)}',
                          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        );
                      }).toList(),
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 48,
                        getTitlesWidget: (value, meta) => Text(
                          _shortMoney(value),
                          style: TextStyle(fontSize: Responsive.small(context), color: AppTheme.textColor),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        interval: interval,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i < 0 || i >= points.length) return const SizedBox.shrink();
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              points[i].label,
                              style: TextStyle(fontSize: Responsive.small(context), color: AppTheme.textColor),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  gridData: _sharedGridData(),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (var i = 0; i < points.length; i++)
                          FlSpot(i.toDouble(), points[i].cumulativeBalance),
                      ],
                      isCurved: true,
                      curveSmoothness: 0.2,
                      color: AppTheme.accentColor,
                      barWidth: 2.5,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            AppTheme.accentColor.withValues(alpha: 0.25),
                            AppTheme.accentColor.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thin wrapper so both charts share one faint horizontal grid, matching
/// across the bar and line charts without repeating the same FlGridData
/// literal twice.
FlGridData _sharedGridData() => FlGridData(
      show: true,
      drawVerticalLine: false,
      getDrawingHorizontalLine: (value) => FlLine(
        color: AppTheme.textColor.withValues(alpha: 0.08),
        strokeWidth: 1,
      ),
    );
