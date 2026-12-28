import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../utils/spend_stats.dart';
import '../../utils/theme.dart';

List<DateTime> _daysIn(DateTimeRange range) => [
      for (var d = DateUtils.dateOnly(range.start);
          !d.isAfter(range.end);
          d = DateTime(d.year, d.month, d.day + 1))
        d,
    ];

double _highest(Map<DateTime, SpendStats> days) =>
    days.values.fold(1, (h, d) => d.total > h ? d.total : h);

/// A bar for every day of a week or a month.
class DayBars extends StatelessWidget {
  const DayBars(
      {super.key,
      required this.range,
      required this.days,
      required this.color,
      required this.selected,
      required this.onSelected});

  final DateTimeRange range;
  final Map<DateTime, SpendStats> days;
  final Color color;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    const height = 110.0;
    final list = _daysIn(range);
    final highest = _highest(days);
    final label = Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10);
    final week = list.length <= 7;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
        child: Row(
          children: [
            for (final day in list)
              Expanded(
                child: InkWell(
                  key: ValueKey('bar-${day.month}-${day.day}'),
                  onTap: () => onSelected(day),
                  child: Column(
                    children: [
                      Container(
                        height: height,
                        alignment: Alignment.bottomCenter,
                        padding:
                            EdgeInsets.symmetric(horizontal: week ? 12 : 1),
                        child: Container(
                          height: days[day] == null
                              ? 3
                              : (height * days[day]!.total / highest)
                                  .clamp(3, height),
                          decoration: BoxDecoration(
                            color: color.withValues(
                                alpha: day == selected ? 1 : 0.45),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      // A month has no room to number every day.
                      Text(
                        week
                            ? DateFormat('E').format(day)
                            : (day.day % 5 == 1 ? '${day.day}' : ''),
                        style: label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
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

/// The days of a week or a month laid out as a calendar, brighter for a day
/// with more money.
class DayGrid extends StatelessWidget {
  const DayGrid(
      {super.key,
      required this.range,
      required this.days,
      required this.selected,
      required this.onSelected});

  final DateTimeRange range;
  final Map<DateTime, SpendStats> days;
  final DateTime? selected;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final list = _daysIn(range);
    final highest = _highest(days);
    final label = Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11);
    // Blank squares so that the first day falls under its weekday.
    final cells = <DateTime?>[
      for (var i = 1; i < list.first.weekday; i++) null,
      ...list,
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    Widget cell(DateTime? day) {
      if (day == null) return const Expanded(child: SizedBox.shrink());
      final total = days[day]?.total ?? 0;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: InkWell(
            key: ValueKey('day-${day.month}-${day.day}'),
            onTap: () => onSelected(day),
            child: Container(
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: total <= 0
                    ? AppTheme.textColor.withValues(alpha: 0.07)
                    : AppTheme.accentColor
                        .withValues(alpha: 0.25 + 0.75 * total / highest),
                borderRadius: BorderRadius.circular(8),
                border: day == selected
                    ? Border.all(color: AppTheme.textColor, width: 1.5)
                    : null,
              ),
              // Readable on the dim squares and the bright ones alike.
              child: Text('${day.day}',
                  style: label?.copyWith(
                      color: total >= highest * 0.6
                          ? AppTheme.primaryColor
                          : AppTheme.textColor)),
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
            Row(children: [
              // 1 January 2024 was a Monday.
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Text(DateFormat('E').format(DateTime(2024, 1, 1 + i)),
                      textAlign: TextAlign.center, style: label),
                ),
            ]),
            for (var row = 0; row < cells.length; row += 7)
              Row(children: [for (var i = 0; i < 7; i++) cell(cells[row + i])]),
          ],
        ),
      ),
    );
  }
}
