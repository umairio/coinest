import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/monthly_trend_point.dart';
import '../models/transaction_type.dart';
import '../models/period_summary.dart';
import '../providers/finance_provider.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import 'spend_detail_page.dart';
import 'transactions_list_screen.dart';
import 'widgets/day_views.dart';
import 'widgets/flow_tile.dart';
import 'widgets/spending_calendar.dart';
import '../utils/spend_stats.dart';
import 'widgets/month_grid.dart';
import 'widgets/names_view.dart';
import 'widgets/category_progress_card.dart';
import 'widgets/monthly_trend_charts.dart';

enum ReportPeriod { weekly, monthly, quarterly, yearly, allTime, custom }

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  ReportPeriod _period = ReportPeriod.monthly;

  /// Grouped by description instead of by category.
  bool _byName = false;
  DateTime _anchorDate = DateTime.now();
  DateTimeRange? _customRange;
  bool _netSavingsHidden = false;

  /// Monday to Sunday.
  DateTimeRange _weekRangeFor(DateTime anchor) {
    final monday = anchor.day - anchor.weekday + 1;
    return DateTimeRange(
      start: DateTime(anchor.year, anchor.month, monday),
      end: DateTime(anchor.year, anchor.month, monday + 6, 23, 59, 59),
    );
  }

  DateTimeRange _quarterRangeFor(DateTime anchor) {
    final qStartMonth = ((anchor.month - 1) ~/ 3) * 3 + 1;
    return DateTimeRange(
      start: DateTime(anchor.year, qStartMonth, 1),
      end: DateTime(anchor.year, qStartMonth + 3, 0, 23, 59, 59),
    );
  }

  DateTimeRange _yearRangeFor(DateTime anchor) {
    return DateTimeRange(
        start: DateTime(anchor.year, 1, 1),
        end: DateTime(anchor.year, 12, 31, 23, 59, 59));
  }

  DateTimeRange _currentRange(FinanceProvider provider) {
    switch (_period) {
      case ReportPeriod.weekly:
        return _weekRangeFor(_anchorDate);
      case ReportPeriod.monthly:
        return provider.monthRange(_anchorDate);
      case ReportPeriod.quarterly:
        return _quarterRangeFor(_anchorDate);
      case ReportPeriod.yearly:
        return _yearRangeFor(_anchorDate);
      case ReportPeriod.allTime:
        return provider.allTimeRange;
      case ReportPeriod.custom:
        final now = DateTime.now();
        return _customRange ?? DateTimeRange(start: now, end: now);
    }
  }

  String _currentLabel() {
    switch (_period) {
      case ReportPeriod.weekly:
        final week = _weekRangeFor(_anchorDate);
        return '${DateFormat('d MMM').format(week.start)} - '
            '${DateFormat('d MMM').format(week.end)}';
      case ReportPeriod.monthly:
        return DateFormat('MMMM yyyy').format(_anchorDate);
      case ReportPeriod.quarterly:
        final q = ((_anchorDate.month - 1) ~/ 3) + 1;
        return 'Q$q ${_anchorDate.year}';
      case ReportPeriod.yearly:
        return '${_anchorDate.year}';
      case ReportPeriod.allTime:
        return 'All Time';
      case ReportPeriod.custom:
        if (_customRange == null) return 'Custom Range';
        return '${DateFormat('d MMM yyyy').format(_customRange!.start)} - '
            '${DateFormat('d MMM yyyy').format(_customRange!.end)}';
    }
  }

  void _step(int direction) {
    setState(() {
      switch (_period) {
        case ReportPeriod.weekly:
          _anchorDate = DateTime(_anchorDate.year, _anchorDate.month,
              _anchorDate.day + 7 * direction);
          break;
        case ReportPeriod.monthly:
          _anchorDate =
              DateTime(_anchorDate.year, _anchorDate.month + direction, 1);
          break;
        case ReportPeriod.quarterly:
          _anchorDate =
              DateTime(_anchorDate.year, _anchorDate.month + direction * 3, 1);
          break;
        case ReportPeriod.yearly:
          _anchorDate =
              DateTime(_anchorDate.year + direction, _anchorDate.month, 1);
          break;
        case ReportPeriod.allTime:
        case ReportPeriod.custom:
          break;
      }
    });
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now,
      initialDateRange: _customRange ??
          DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now),
    );
    if (!mounted || picked == null) return;
    setState(() {
      _period = ReportPeriod.custom;
      _customRange = DateTimeRange(
        start: picked.start,
        end: DateTime(
            picked.end.year, picked.end.month, picked.end.day, 23, 59, 59),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FinanceProvider>(
      builder: (context, provider, child) {
        final range = _currentRange(provider);
        final label = _currentLabel();
        final summary = provider.summarizeRange(range, label: label);
        final showTrends =
            _period != ReportPeriod.monthly && _period != ReportPeriod.weekly;
        final trendPoints = showTrends
            ? provider.monthlyTrendForRange(range)
            : const <MonthlyTrendPoint>[];

        return SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.padding(context)) +
              EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Category')),
                  ButtonSegment(value: true, label: Text('Names')),
                ],
                selected: {_byName},
                showSelectedIcon: false,
                onSelectionChanged: (picked) =>
                    setState(() => _byName = picked.first),
              ),
              SizedBox(height: Responsive.spacing(context)),
              _buildPeriodSelector(context),
              if (_byName) ...[
                SizedBox(height: Responsive.spacing(context)),
                _buildRangeNavigator(context),
              ],
              SizedBox(height: Responsive.spacing(context)),
              if (_byName)
                NamesView(
                  transactions: provider.allTransactions,
                  range: _period == ReportPeriod.allTime ? null : range,
                  periodLabel: label,
                )
              else ...[
                _buildFlowTile(provider, summary, label),
                SizedBox(height: Responsive.spacing(context)),
                _buildContributions(provider, summary, range),
                SizedBox(height: Responsive.spacing(context)),
                _buildIncomeCategoryProgress(context, summary),
                SizedBox(height: Responsive.spacing(context)),
                _buildExpenseCategoryProgress(context, summary),
                SizedBox(height: Responsive.spacing(context)),
                if (showTrends) ...[
                  SizedBox(height: Responsive.spacing(context)),
                  SavingsTrendCard(points: trendPoints),
                  SizedBox(height: Responsive.spacing(context)),
                  BalanceTrendCard(points: trendPoints),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildPeriodSelector(BuildContext context) {
    const periods = [
      (value: ReportPeriod.weekly, label: 'Weekly'),
      (value: ReportPeriod.monthly, label: 'Monthly'),
      (value: ReportPeriod.quarterly, label: 'Quarterly'),
      (value: ReportPeriod.yearly, label: 'Yearly'),
      (value: ReportPeriod.allTime, label: 'All-Time'),
      (value: ReportPeriod.custom, label: 'Custom'),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: periods
          .map((period) => ChoiceChip(
                label: Text(period.label),
                selected: _period == period.value,
                onSelected: (_) {
                  if (_period == period.value) return;
                  if (period.value == ReportPeriod.custom) {
                    _pickCustomRange();
                    return;
                  }
                  setState(() {
                    _period = period.value;
                    _anchorDate = DateTime.now();
                  });
                },
              ))
          .toList(),
    );
  }

  Widget _buildRangeNavigator(BuildContext context) {
    final showChevrons = _period == ReportPeriod.weekly ||
        _period == ReportPeriod.monthly ||
        _period == ReportPeriod.quarterly ||
        _period == ReportPeriod.yearly;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (showChevrons)
          IconButton(
            tooltip: 'Previous period',
            icon: const Icon(Icons.chevron_left),
            onPressed: () => _step(-1),
          ),
        Flexible(
          child: Text(
            _currentLabel(),
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
        ),
        if (showChevrons)
          IconButton(
            tooltip: 'Next period',
            icon: const Icon(Icons.chevron_right),
            onPressed: () => _step(1),
          ),
        if (_period == ReportPeriod.custom)
          TextButton.icon(
            onPressed: _pickCustomRange,
            icon: const Icon(Icons.date_range),
            label: const Text('Pick Range'),
          ),
      ],
    );
  }

  Widget _buildExpenseCategoryProgress(BuildContext context, dynamic summary) {
    final categoryTotals = summary.expenseCategoryTotals as Map<String, double>;
    final total = summary.expenses as double;
    final rows = categoryTotals.entries.map((e) {
      final ratio = total <= 0 ? 0.0 : (e.value / total).clamp(0.0, 1.0);
      return CategoryProgressRow(
        category: e.key,
        amount: e.value,
        ratio: ratio,
        color: AppTheme.errorColor,
        onTap: () => _openCategory(context, e.key, TransactionType.expense),
      );
    }).toList();

    return CategoryProgressCard(
      title: 'Expense Categories',
      totalLabel: 'Total Expenses',
      totalAmount: total,
      totalColor: AppTheme.errorColor,
      rows: rows,
      emptyMessage: 'No expenses in this period',
    );
  }

  Widget _buildIncomeCategoryProgress(BuildContext context, dynamic summary) {
    final categoryTotals = summary.incomeCategoryTotals as Map<String, double>;
    final total = summary.income as double;
    final rows = categoryTotals.entries.map((e) {
      final ratio = total <= 0 ? 0.0 : (e.value / total).clamp(0.0, 1.0);
      return CategoryProgressRow(
        category: e.key,
        amount: e.value,
        ratio: ratio,
        color: AppTheme.incomeColor,
        onTap: () => _openCategory(context, e.key, TransactionType.income),
      );
    }).toList();

    return CategoryProgressCard(
      title: 'Income Categories',
      totalLabel: 'Total Income',
      totalAmount: total,
      totalColor: AppTheme.incomeColor,
      rows: rows,
      emptyMessage: 'No income in this period',
    );
  }

  /// The period [steps] away from the one holding [date].
  DateTime _shifted(ReportPeriod period, DateTime date, int steps) =>
      switch (period) {
        ReportPeriod.weekly =>
          DateTime(date.year, date.month, date.day + 7 * steps),
        ReportPeriod.quarterly => DateTime(date.year, date.month + 3 * steps),
        ReportPeriod.yearly => DateTime(date.year + steps),
        _ => DateTime(date.year, date.month + steps),
      };

  DateTimeRange _rangeOf(
          FinanceProvider provider, ReportPeriod period, DateTime date) =>
      switch (period) {
        ReportPeriod.weekly => _weekRangeFor(date),
        ReportPeriod.quarterly => _quarterRangeFor(date),
        ReportPeriod.yearly => _yearRangeFor(date),
        _ => provider.monthRange(date),
      };

  /// What a tap on a bar or square opens: all-time goes to years, and custom
  /// ranges to months.
  void _show(ReportPeriod period, DateTime date) => setState(() {
        _period = period;
        _anchorDate = date;
      });

  Widget _buildFlowTile(
      FinanceProvider provider, PeriodSummary summary, String label) {
    final now = DateTime.now();
    final stepped =
        _period != ReportPeriod.allTime && _period != ReportPeriod.custom;
    final barPeriod = switch (_period) {
      ReportPeriod.allTime => ReportPeriod.yearly,
      ReportPeriod.custom => ReportPeriod.monthly,
      final period => period,
    };

    final starts = <DateTime>[];
    DateTime startOf(DateTime d) => _rangeOf(provider, barPeriod, d).start;
    if (stepped) {
      // Six periods ending now, unless an older one is being looked at.
      final picked = startOf(_anchorDate);
      var last = startOf(now);
      if (picked.isBefore(startOf(_shifted(barPeriod, last, -5))) ||
          picked.isAfter(last)) {
        last = picked;
      }
      for (var i = 5; i >= 0; i--) {
        starts.add(startOf(_shifted(barPeriod, last, -i)));
      }
    } else {
      final end = summary.range.end;
      for (var d = startOf(summary.range.start);
          !d.isAfter(end);
          d = startOf(_shifted(barPeriod, d, 1))) {
        starts.add(d);
      }
      if (starts.length > 6) starts.removeRange(0, starts.length - 6);
    }

    final format = switch (barPeriod) {
      ReportPeriod.weekly => DateFormat('d MMM'),
      ReportPeriod.quarterly => DateFormat('QQQ yy'),
      ReportPeriod.yearly => DateFormat('yyyy'),
      _ => DateFormat('MMM'),
    };

    return FlowTile(
      title: label,
      income: summary.income,
      expenses: summary.expenses,
      savedHidden: !_netSavingsHidden,
      onToggleSaved: () =>
          setState(() => _netSavingsHidden = !_netSavingsHidden),
      onPrevious: stepped
          ? () => _show(_period, _shifted(_period, _anchorDate, -1))
          : null,
      onNext: stepped
          ? () => _show(_period, _shifted(_period, _anchorDate, 1))
          : null,
      bars: [
        for (final start in starts)
          () {
            final one =
                provider.summarizeRange(_rangeOf(provider, barPeriod, start));
            return FlowBar(
              start: start,
              label: format.format(start),
              income: one.income,
              expenses: one.expenses,
              picked: stepped && start == startOf(_anchorDate),
            );
          }(),
      ],
      onPick: (start) => _show(barPeriod, start),
    );
  }

  /// The contribution grid that suits the length of the period.
  Widget _buildContributions(
      FinanceProvider provider, PeriodSummary summary, DateTimeRange range) {
    final stats = SpendStats(summary.transactions.where((t) => t.isExpense));
    final days = range.duration.inDays;

    if (_period == ReportPeriod.quarterly || _period == ReportPeriod.yearly) {
      final now = DateTime.now();
      return SpendingCalendar(
        key: ValueKey(range),
        transactions: stats.transactions,
        today: range.end.isBefore(now) ? range.end : now,
      );
    }
    if (_period == ReportPeriod.allTime || days > 31) {
      return MonthGrid(
        months: stats.months,
        selected: DateTime(DateTime.now().year, DateTime.now().month),
        onSelected: (month) => _show(ReportPeriod.monthly, month),
      );
    }
    return DayGrid(
      range: range,
      days: stats.days,
      selected: null,
      onSelected: (day) {
        final onDay = stats.days[day];
        if (onDay == null) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => TransactionsListScreen(
              periodLabel: DateFormat('EEEE, d MMMM').format(day),
              transactions: onDay.transactions,
            ),
          ),
        );
      },
    );
  }

  void _openCategory(
          BuildContext context, String category, TransactionType type) =>
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SpendDetailPage.category(
            category,
            type,
            range: _period == ReportPeriod.allTime
                ? null
                : _currentRange(context.read<FinanceProvider>()),
            periodLabel: _currentLabel(),
          ),
        ),
      );
}
