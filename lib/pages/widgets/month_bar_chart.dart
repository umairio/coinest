import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/period_summary.dart';
import '../../utils/theme.dart';

/// A pair of bars (money in, money out) for every month. Tapping a month
/// picks it.
class MonthBarChart extends StatefulWidget {
  const MonthBarChart(
      {super.key,
      required this.history,
      required this.selected,
      required this.onSelected,
      this.today,
      this.showIncome = true,
      this.showExpenses = true});

  final bool showIncome;
  final bool showExpenses;

  /// Months that have transactions, in any order.
  final List<PeriodSummary> history;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  /// The last month shown; only tests set it.
  final DateTime? today;

  @override
  State<MonthBarChart> createState() => _MonthBarChartState();
}

class _MonthBarChartState extends State<MonthBarChart> {
  static const _barHeight = 110.0;
  static const _monthWidth = 46.0;

  final _selectedKey = GlobalKey();

  static DateTime _month(DateTime d) => DateTime(d.year, d.month);

  @override
  void initState() {
    super.initState();
    _reveal();
  }

  @override
  void didUpdateWidget(MonthBarChart old) {
    super.didUpdateWidget(old);
    if (_month(old.selected) != _month(widget.selected)) _reveal();
  }

  /// Scrolls sideways to the picked month, as the arrows can move past what
  /// is on screen.
  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _selectedKey.currentContext;
      if (!mounted || context == null) return;
      final box = context.findRenderObject()!;
      // Only the chart's own scroll view: the page must not jump.
      Scrollable.of(context)
          .position
          .ensureVisible(box, alignment: 0.5, duration: Durations.short4);
    });
  }

  @override
  Widget build(BuildContext context) {
    final byMonth = {for (final m in widget.history) _month(m.range.start): m};
    final now = _month(widget.today ?? DateTime.now());
    // From the first month with data, and never fewer than six.
    var first = DateTime(now.year, now.month - 5);
    for (final month in byMonth.keys) {
      if (month.isBefore(first)) first = month;
    }
    final months = [
      for (var m = first; !m.isAfter(now); m = DateTime(m.year, m.month + 1)) m,
    ];
    final highest = widget.history
        .fold(1.0, (h, m) => math.max(h, math.max(m.income, m.expenses)));
    final label = Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11);

    Widget bar(double value, Color color, bool picked) => Container(
          width: 11,
          height: value <= 0 ? 3 : math.max(3, _barHeight * value / highest),
          decoration: BoxDecoration(
            color: color.withValues(alpha: picked ? 1 : 0.35),
            borderRadius: BorderRadius.circular(6),
          ),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          child: Row(
            children: [
              for (final month in months)
                Builder(builder: (context) {
                  final picked = month == _month(widget.selected);
                  final data = byMonth[month];
                  return Semantics(
                    label: DateFormat('MMMM yyyy').format(month),
                    button: true,
                    selected: picked,
                    child: InkWell(
                      key: ValueKey(month),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => widget.onSelected(month),
                      child: SizedBox(
                        key: picked ? _selectedKey : null,
                        width: _monthWidth,
                        child: Column(
                          children: [
                            SizedBox(
                              height: _barHeight,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  if (widget.showIncome)
                                    bar(data?.income ?? 0, AppTheme.incomeColor,
                                        picked),
                                  if (widget.showIncome && widget.showExpenses)
                                    const SizedBox(width: 3),
                                  if (widget.showExpenses)
                                    bar(data?.expenses ?? 0,
                                        AppTheme.errorColor, picked),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(DateFormat('MMM').format(month),
                                style: picked
                                    ? label?.copyWith(
                                        color: AppTheme.textColor,
                                        fontWeight: FontWeight.w700)
                                    : label),
                            // The year, where it changes.
                            Text(
                                month == months.first || month.month == 1
                                    ? '${month.year}'
                                    : '',
                                style: label?.copyWith(fontSize: 10)),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
