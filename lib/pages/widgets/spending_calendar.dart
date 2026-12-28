import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/transaction_record.dart';
import '../../utils/theme.dart';
import '../transactions_list_screen.dart';

/// A year of spending as a contribution calendar: one square a day, weeks in
/// columns, darker for a bigger day. Tapping a day shows its total, and
/// tapping that total lists the day's expenses.
class SpendingCalendar extends StatefulWidget {
  const SpendingCalendar({super.key, required this.transactions, this.today});

  final List<TransactionRecord> transactions;

  /// The last day shown; only tests set it.
  final DateTime? today;

  @override
  State<SpendingCalendar> createState() => _SpendingCalendarState();
}

class _SpendingCalendarState extends State<SpendingCalendar> {
  static const _weeks = 53;
  static const _cell = 15.0;
  static const _gap = 3.0;
  static const _monthHeight = 18.0;
  static final _money =
      NumberFormat.currency(symbol: 'Rs. ', locale: 'en_PK', decimalDigits: 0);

  DateTime? _selected;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    final today = _day(widget.today ?? DateTime.now());
    // Monday of the first column.
    final start = DateTime(
        today.year, today.month, today.day - today.weekday + 1 - 7 * 52);

    final days = <DateTime, List<TransactionRecord>>{};
    for (final t in widget.transactions) {
      final day = _day(t.date);
      if (t.isIncome || day.isBefore(start) || day.isAfter(today)) continue;
      (days[day] ??= []).add(t);
    }
    double total(DateTime day) =>
        (days[day] ?? []).fold(0, (sum, t) => sum + t.amount);

    // Shades split the spending days into four equal groups, so one rent
    // payment does not leave every other day looking empty.
    final sorted = [for (final day in days.keys) total(day)]..sort();
    final cuts = sorted.isEmpty
        ? const <double>[]
        : [for (var i = 1; i < 4; i++) sorted[sorted.length * i ~/ 4]];

    Color shade(double amount) {
      if (amount <= 0) return AppTheme.textColor.withValues(alpha: 0.07);
      final level = cuts.where((cut) => amount > cut).length;
      return AppTheme.accentColor
          .withValues(alpha: const [0.28, 0.5, 0.74, 1.0][level]);
    }

    final label = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(fontSize: 11, height: 1.2);
    final selected = _selected;

    Widget week(int index) {
      DateTime at(int weekday) =>
          DateTime(start.year, start.month, start.day + 7 * index + weekday);
      // Name a month above its first week.
      final startsMonth = index == 0 || at(0).month != at(-7).month;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _cell + _gap,
            height: _monthHeight,
            child: startsMonth && index > 0
                ? OverflowBox(
                    alignment: Alignment.topLeft,
                    maxWidth: 40,
                    child: Text(DateFormat('MMM').format(at(0)), style: label),
                  )
                : null,
          ),
          for (var weekday = 0; weekday < 7; weekday++)
            if (at(weekday).isAfter(today))
              const SizedBox(width: _cell + _gap, height: _cell + _gap)
            else
              Semantics(
                label: '${DateFormat('d MMMM').format(at(weekday))}, '
                    '${_money.format(total(at(weekday)))} spent',
                button: true,
                child: GestureDetector(
                  key: ValueKey(at(weekday)),
                  onTap: () => setState(() => _selected = at(weekday)),
                  child: Container(
                    width: _cell,
                    height: _cell,
                    margin: const EdgeInsets.only(right: _gap, bottom: _gap),
                    decoration: BoxDecoration(
                      color: shade(total(at(weekday))),
                      borderRadius: BorderRadius.circular(4),
                      border: at(weekday) == selected
                          ? Border.all(color: AppTheme.textColor, width: 1.5)
                          : null,
                    ),
                  ),
                ),
              ),
        ],
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Spending Calendar',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: _monthHeight, right: 6),
                  child: Column(
                    children: [
                      for (final name in ['Mon', '', 'Wed', '', 'Fri', '', ''])
                        SizedBox(
                            height: _cell + _gap,
                            child: Text(name, style: label)),
                    ],
                  ),
                ),
                // Opens at this week; swipe to go back.
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: Row(
                      children: [for (var i = 0; i < _weeks; i++) week(i)],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (selected == null)
              Text('Tap a day to see what you spent.', style: label)
            else
              InkWell(
                onTap: days[selected] == null
                    ? null
                    : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => TransactionsListScreen(
                              periodLabel:
                                  DateFormat('d MMMM yyyy').format(selected),
                              transactions: days[selected]!,
                            ),
                          ),
                        ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${DateFormat('EEE, d MMM').format(selected)}  ·  '
                        '${_money.format(total(selected))} spent',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    if (days[selected] != null)
                      Icon(Icons.chevron_right, color: AppTheme.mutedTextColor),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
