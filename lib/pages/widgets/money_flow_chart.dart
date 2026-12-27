import 'package:flutter/material.dart';

import '../../models/period_summary.dart';
import '../../utils/theme.dart';
import 'smooth_chart_card.dart';

/// "Money in vs money out" over the given months, oldest first.
class MoneyFlowChart extends StatelessWidget {
  const MoneyFlowChart({super.key, required this.months});

  final List<PeriodSummary> months;

  @override
  Widget build(BuildContext context) {
    return SmoothChartCard(
      title: TextSpan(children: [
        const TextSpan(
            text: 'Money In', style: TextStyle(color: AppTheme.incomeColor)),
        const TextSpan(text: ' vs '),
        TextSpan(
            text: 'Money Out', style: TextStyle(color: AppTheme.errorColor)),
      ]),
      months: [for (final m in months) m.range.start],
      series: [
        (
          color: AppTheme.incomeColor,
          values: [for (final m in months) m.income]
        ),
        (
          color: AppTheme.errorColor,
          values: [for (final m in months) m.expenses]
        ),
      ],
    );
  }
}
