import 'package:flutter/material.dart';

import '../../models/monthly_trend_point.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';
import 'smooth_chart_card.dart';

Widget _needMoreMonths(BuildContext context, String what) => Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Center(
          child: Text(
            'Need at least 2 months of data to show a $what trend',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );

/// Each month's net savings (income - expenses), for the Quarterly, Yearly
/// and All-Time reports.
class SavingsTrendCard extends StatelessWidget {
  const SavingsTrendCard({super.key, required this.points});

  final List<MonthlyTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) return _needMoreMonths(context, 'savings');
    return SmoothChartCard(
      title: const TextSpan(text: 'Monthly Net Savings'),
      months: [for (final p in points) p.month],
      series: [
        (
          color: AppTheme.incomeColor,
          values: [for (final p in points) p.netSavings]
        ),
      ],
    );
  }
}

/// Running balance at the end of each month, for the same reports.
class BalanceTrendCard extends StatelessWidget {
  const BalanceTrendCard({super.key, required this.points});

  final List<MonthlyTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) return _needMoreMonths(context, 'balance');
    return SmoothChartCard(
      title: const TextSpan(text: 'Total Balance Over Time'),
      months: [for (final p in points) p.month],
      series: [
        (
          color: AppTheme.accentColor,
          values: [for (final p in points) p.cumulativeBalance]
        ),
      ],
    );
  }
}
