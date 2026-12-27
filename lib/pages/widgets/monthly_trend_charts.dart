import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../models/monthly_trend_point.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

String _shortMoney(double n) {
  final v = n.abs();
  if (v >= 1000000) {
    return '${(n / 1000000).toStringAsFixed(v >= 10000000 ? 0 : 1)}M';
  }
  if (v >= 1000) return '${(n / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}K';
  return n.toStringAsFixed(0);
}

/// True when every point falls in the same calendar year, so the year can
/// be dropped from the x-axis month labels (it would just be noise).
bool _sameYear(List<MonthlyTrendPoint> points) =>
    points.every((p) => p.month.year == points.first.month.year);

/// Month label for one point. Drops the year when every point shares one
/// (nothing to disambiguate); includes it otherwise, e.g. for an All-Time
/// range spanning several years.
String _monthLabel(MonthlyTrendPoint p, bool sameYear) =>
    DateFormat(sameYear ? 'MMM' : 'MMM yy').format(p.month);

/// Pixel width reserved per month so labels never overlap - every month
/// gets its own label (nothing thinned out), and the chart scrolls
/// horizontally once there are more months than fit on screen.
const double _pxPerPoint = 60;

/// Ceils [rawMax] up to the next multiple of [majorStep], then adds one
/// more full step of headroom above it so the tallest bar/point never
/// touches the top of the chart.
double _dynamicMax(double rawMax, double majorStep) {
  if (rawMax <= 0) return majorStep;
  final steps = (rawMax / majorStep).ceil();
  return (steps + 1) * majorStep;
}

/// One faint grid line per [minorStep], with the line at every
/// [majorStep] drawn a little stronger so the major/minor rhythm reads at
/// a glance; axis text labels only ever land on the major lines.
FlGridData _gridData(double majorStep, double minorStep) => FlGridData(
      show: true,
      drawVerticalLine: false,
      horizontalInterval: minorStep,
      getDrawingHorizontalLine: (value) {
        final isMajor = (value % majorStep).abs() < 0.01 ||
            (value % majorStep).abs() > majorStep - 0.01;
        return FlLine(
          color: AppTheme.textColor.withValues(alpha: isMajor ? 0.16 : 0.06),
          strokeWidth: isMajor ? 1 : 0.75,
        );
      },
    );

Widget _yAxisLabel(BuildContext context, double value) => Text(
      _shortMoney(value),
      style: TextStyle(
          fontSize: Responsive.small(context), color: AppTheme.textColor),
    );

/// Titles config for the fixed (non-scrolling) y-axis strip: shows the
/// money labels, and reserves the exact same bottom space as the
/// scrollable chart's month labels (just without drawing anything there)
/// so the two charts' plot areas line up pixel-for-pixel vertically.
FlTitlesData _pinnedAxisTitles(
        BuildContext context, double majorStep, double leftReservedSize) =>
    FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: leftReservedSize,
          interval: majorStep,
          getTitlesWidget: (value, meta) => _yAxisLabel(context, value),
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 28,
          getTitlesWidget: (value, meta) => const SizedBox.shrink(),
        ),
      ),
    );

/// Titles config for the scrollable chart itself: month labels along the
/// bottom, no y-axis (that's drawn once, pinned, alongside it).
FlTitlesData _scrollableChartTitles(
  List<MonthlyTrendPoint> points,
  bool sameYear,
  BuildContext context, {
  required int Function(double value) indexOf,
}) =>
    FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 28,
          interval: 1,
          getTitlesWidget: (value, meta) {
            final i = indexOf(value);
            if (i < 0 || i >= points.length) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                _monthLabel(points[i], sameYear),
                style: TextStyle(
                    fontSize: Responsive.small(context),
                    color: AppTheme.textColor),
              ),
            );
          },
        ),
      ),
    );

/// Bar chart of each month's net savings (income - expenses), colored by
/// sign, for the Quarterly/Yearly/All-Time reports.
class SavingsTrendCard extends StatelessWidget {
  final List<MonthlyTrendPoint> points;

  const SavingsTrendCard({super.key, required this.points});

  static const double _majorStep = 10000;
  static const double _minorStep =
      _majorStep / 4; // major step, 3 minor lines inside it
  static const double _minY = -50000;
  static const double _maxY = 50000;
  static const double _leftReservedSize = 40;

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

    final sameYear = _sameYear(points);
    final barWidth = (_pxPerPoint * 0.32).clamp(6.0, 22.0);
    // One empty slot reserved on each side so the first/last bar's label
    // isn't flush against - and clipped by - the chart edge.
    final slots = points.length + 2;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Monthly Net Savings',
                style: Theme.of(context).textTheme.titleLarge),
            SizedBox(height: Responsive.spacing2(context)),
            SizedBox(
              height: Responsive.getChartDimensions(context),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Fixed y-axis: stays put while the plot below scrolls.
                  SizedBox(
                    width: _leftReservedSize,
                    child: BarChart(
                      BarChartData(
                        minY: _minY,
                        maxY: _maxY,
                        barGroups: const [],
                        barTouchData: BarTouchData(enabled: false),
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: _pinnedAxisTitles(
                            context, _majorStep, _leftReservedSize),
                      ),
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = (slots * _pxPerPoint)
                            .clamp(constraints.maxWidth, double.infinity);
                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: width,
                            child: BarChart(
                              BarChartData(
                                alignment: BarChartAlignment.spaceEvenly,
                                maxY: _maxY,
                                minY: _minY,
                                barTouchData: BarTouchData(
                                  touchTooltipData: BarTouchTooltipData(
                                    tooltipRoundedRadius: 8,
                                    tooltipPadding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 8),
                                    fitInsideHorizontally: true,
                                    fitInsideVertically: true,
                                    getTooltipItem:
                                        (group, groupIndex, rod, rodIndex) {
                                      if (group.x < 0 ||
                                          group.x >= points.length) {
                                        return null;
                                      }
                                      final p = points[group.x.toInt()];
                                      return BarTooltipItem(
                                        '${_monthLabel(p, sameYear)}\nRs ${p.netSavings.toStringAsFixed(0)}',
                                        TextStyle(
                                            color: AppTheme.textColor,
                                            fontWeight: FontWeight.bold),
                                      );
                                    },
                                  ),
                                ),
                                extraLinesData: ExtraLinesData(
                                  horizontalLines: [
                                    HorizontalLine(
                                      y: 0,
                                      color: AppTheme.textColor
                                          .withValues(alpha: 0.3),
                                      strokeWidth: 1.2,
                                    ),
                                  ],
                                ),
                                titlesData: _scrollableChartTitles(
                                  points,
                                  sameYear,
                                  context,
                                  indexOf: (value) => value.toInt(),
                                ),
                                gridData: _gridData(_majorStep, _minorStep),
                                borderData: FlBorderData(show: false),
                                barGroups: [
                                  // Invisible edge-padding slots (see `slots` above).
                                  BarChartGroupData(x: -1, barRods: [
                                    BarChartRodData(
                                        toY: 0, color: Colors.transparent)
                                  ]),
                                  for (var i = 0; i < points.length; i++)
                                    BarChartGroupData(
                                      x: i,
                                      barRods: [
                                        BarChartRodData(
                                          toY: points[i].netSavings,
                                          color: points[i].netSavings >= 0
                                              ? AppTheme.accentColor
                                              : AppTheme.errorColor,
                                          width: barWidth,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                      ],
                                    ),
                                  BarChartGroupData(
                                    x: points.length,
                                    barRods: [
                                      BarChartRodData(
                                          toY: 0, color: Colors.transparent)
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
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

  static const double _majorStep = 60000;
  static const double _minorStep =
      _majorStep / 3; // major step, 2 minor lines inside it
  static const double _minY = 0;
  static const double _leftReservedSize = 46;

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

    final maxBalance =
        points.map((p) => p.cumulativeBalance).reduce((a, b) => a > b ? a : b);
    final maxY = _dynamicMax(maxBalance, _majorStep);
    final sameYear = _sameYear(points);
    // Dots for every point get cluttered once there are many months; keep
    // them only while the line is short enough for dots to stay legible.
    final showDots = points.length <= 15;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total Balance Over Time',
                style: Theme.of(context).textTheme.titleLarge),
            SizedBox(height: Responsive.spacing2(context)),
            SizedBox(
              height: Responsive.getChartDimensions(context),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Fixed y-axis: stays put while the plot below scrolls.
                  SizedBox(
                    width: _leftReservedSize,
                    child: LineChart(
                      LineChartData(
                        minY: _minY,
                        maxY: maxY,
                        lineBarsData: const [],
                        lineTouchData: const LineTouchData(enabled: false),
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: _pinnedAxisTitles(
                            context, _majorStep, _leftReservedSize),
                      ),
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = (points.length * _pxPerPoint)
                            .clamp(constraints.maxWidth, double.infinity);
                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: width,
                            child: LineChart(
                              LineChartData(
                                // A little breathing room past the first/last point so
                                // their labels and dots aren't flush against - and
                                // clipped by - the chart edge.
                                minX: -0.5,
                                maxX: points.length - 0.5,
                                minY: _minY,
                                maxY: maxY,
                                lineTouchData: LineTouchData(
                                  touchTooltipData: LineTouchTooltipData(
                                    tooltipRoundedRadius: 8,
                                    tooltipPadding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 8),
                                    fitInsideHorizontally: true,
                                    fitInsideVertically: true,
                                    getTooltipItems: (spots) => spots.map((s) {
                                      final i = s.x.round();
                                      if (i < 0 || i >= points.length) {
                                        return null;
                                      }
                                      final p = points[i];
                                      return LineTooltipItem(
                                        '${_monthLabel(p, sameYear)}\nRs ${p.cumulativeBalance.toStringAsFixed(0)}',
                                        TextStyle(
                                            color: AppTheme.textColor,
                                            fontWeight: FontWeight.bold),
                                      );
                                    }).toList(),
                                  ),
                                ),
                                titlesData: _scrollableChartTitles(
                                  points,
                                  sameYear,
                                  context,
                                  indexOf: (value) => value.round(),
                                ),
                                gridData: _gridData(_majorStep, _minorStep),
                                borderData: FlBorderData(show: false),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: [
                                      for (var i = 0; i < points.length; i++)
                                        FlSpot(i.toDouble(),
                                            points[i].cumulativeBalance),
                                    ],
                                    isCurved: true,
                                    curveSmoothness: 0.25,
                                    color: AppTheme.accentColor,
                                    barWidth: 3,
                                    dotData: FlDotData(show: showDots),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          AppTheme.accentColor
                                              .withValues(alpha: 0.25),
                                          AppTheme.accentColor
                                              .withValues(alpha: 0.0),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
