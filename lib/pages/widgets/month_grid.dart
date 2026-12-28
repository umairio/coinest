import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../utils/spend_stats.dart';
import '../../utils/theme.dart';

/// Every month since the first one, a row for each year. A brighter square
/// means more money that month.
class MonthGrid extends StatelessWidget {
  const MonthGrid(
      {super.key,
      required this.months,
      required this.selected,
      required this.onSelected});

  final Map<DateTime, SpendStats> months;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final years = {for (final month in months.keys) month.year}.toList()
      ..sort();
    if (years.isEmpty) return const SizedBox.shrink();
    final highest = months.values
        .fold<double>(1, (h, m) => m.total > h ? m.total : h.toDouble());
    final label = Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11);

    Widget cell(DateTime month) {
      final total = months[month]?.total ?? 0;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Semantics(
            label: DateFormat('MMMM yyyy').format(month),
            button: true,
            selected: month == selected,
            child: InkWell(
              key: ValueKey('grid-${month.year}-${month.month}'),
              onTap: () => onSelected(month),
              child: AspectRatio(
                aspectRatio: 0.8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: total <= 0
                        ? AppTheme.textColor.withValues(alpha: 0.07)
                        : AppTheme.accentColor
                            .withValues(alpha: 0.25 + 0.75 * total / highest),
                    borderRadius: BorderRadius.circular(6),
                    border: month == selected
                        ? Border.all(color: AppTheme.textColor, width: 1.5)
                        : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            for (final year in years)
              Row(children: [
                SizedBox(width: 34, child: Text('$year', style: label)),
                for (var m = 1; m <= 12; m++) cell(DateTime(year, m)),
              ]),
            Row(children: [
              const SizedBox(width: 34),
              for (var m = 1; m <= 12; m++)
                Expanded(
                  child: Text(DateFormat('MMMMM').format(DateTime(2000, m)),
                      textAlign: TextAlign.center, style: label),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}
