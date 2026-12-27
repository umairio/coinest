import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../utils/theme.dart';

typedef ChartSeries = ({Color color, List<double> values});

/// The app's line chart: smooth lines with a fading fill, one point a month.
/// Long ranges scroll sideways, opening at the newest month, while the money
/// labels stay put.
class SmoothChartCard extends StatelessWidget {
  const SmoothChartCard(
      {super.key,
      required this.title,
      required this.months,
      required this.series});

  final InlineSpan title;
  final List<DateTime> months;
  final List<ChartSeries> series;

  static const _pointWidth = 40.0;
  static const _height = 180.0;
  static const _axisWidth = 40.0;
  static const _labelHeight = 24.0;

  /// A round step (1, 2 or 5 times a power of ten) giving about four lines.
  static double _step(double span) {
    if (span <= 0) return 1;
    final raw = span / 4;
    final power = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    return [1, 2, 5, 10].firstWhere((m) => m * power >= raw) * power;
  }

  @override
  Widget build(BuildContext context) {
    final values = [for (final s in series) ...s.values];
    final low = values.fold(0.0, math.min);
    final high = values.fold(0.0, math.max);
    final step = _step(high - low);
    final minY = (low / step).floor() * step;
    final maxY = math.max((high / step).ceil() * step, minY + step);
    final label = TextStyle(fontSize: 11, color: AppTheme.mutedTextColor);
    final sameYear = months.every((m) => m.year == months.first.year);
    final gridLine = FlLine(
        color: AppTheme.textColor.withValues(alpha: 0.08), strokeWidth: 1);

    final axis = LineChart(LineChartData(
      minY: minY,
      maxY: maxY,
      lineBarsData: const [],
      lineTouchData: const LineTouchData(enabled: false),
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: _labelHeight,
            getTitlesWidget: (_, __) => const SizedBox.shrink(),
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: _axisWidth,
            interval: step,
            getTitlesWidget: (value, meta) =>
                Text(NumberFormat.compact().format(value), style: label),
          ),
        ),
      ),
    ));

    final plot = LineChart(LineChartData(
      minX: 0,
      maxX: months.length - 1,
      minY: minY,
      maxY: maxY,
      borderData: FlBorderData(show: false),
      gridData: FlGridData(
        horizontalInterval: step,
        verticalInterval: 1,
        getDrawingHorizontalLine: (_) => gridLine,
        getDrawingVerticalLine: (_) => gridLine,
      ),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          fitInsideHorizontally: true,
          fitInsideVertically: true,
          tooltipBgColor: AppTheme.primaryColor,
          getTooltipItems: (spots) => [
            for (final s in spots)
              LineTooltipItem('Rs. ${s.y.toStringAsFixed(0)}',
                  TextStyle(color: s.bar.color, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        leftTitles: const AxisTitles(),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: _labelHeight,
            interval: 1,
            getTitlesWidget: (value, meta) {
              final i = value.round();
              if ((value - i).abs() > 0.01 || i < 0 || i >= months.length) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                    DateFormat(sameYear ? 'MMM' : 'MMM yy').format(months[i]),
                    style: label),
              );
            },
          ),
        ),
      ),
      lineBarsData: [
        for (final s in series)
          LineChartBarData(
            spots: [
              for (final (i, v) in s.values.indexed) FlSpot(i.toDouble(), v),
            ],
            isCurved: true,
            preventCurveOverShooting: true,
            color: s.color,
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  s.color.withValues(alpha: 0.28),
                  s.color.withValues(alpha: 0),
                ],
              ),
            ),
          ),
      ],
    ));

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(TextSpan(
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppTheme.textColor),
              children: [title],
            )),
            const SizedBox(height: 16),
            SizedBox(
              height: _height,
              child: Row(
                children: [
                  SizedBox(width: _axisWidth, child: axis),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        reverse: true,
                        child: SizedBox(
                          width: math.max(constraints.maxWidth,
                              months.length * _pointWidth),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: plot,
                          ),
                        ),
                      ),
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
