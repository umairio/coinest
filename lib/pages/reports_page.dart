import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/period_summary.dart';
import '../providers/finance_provider.dart';
import '../utils/responsive.dart';
import 'widgets/comparison_card.dart';
import 'widgets/empty_state_card.dart';
import 'widgets/period_summary_card.dart';
import 'widgets/pie_chart_card.dart';
import 'widgets/trend_chart_card.dart';

enum ReportPeriod { monthly, quarterly, yearly, allTime, custom }

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  ReportPeriod _period = ReportPeriod.monthly;
  DateTime _anchorDate = DateTime.now();
  DateTimeRange? _customRange;

  DateTimeRange _quarterRangeFor(DateTime anchor) {
    final qStartMonth = ((anchor.month - 1) ~/ 3) * 3 + 1;
    return DateTimeRange(
      start: DateTime(anchor.year, qStartMonth, 1),
      end: DateTime(anchor.year, qStartMonth + 3, 0, 23, 59, 59),
    );
  }

  DateTimeRange _yearRangeFor(DateTime anchor) {
    return DateTimeRange(start: DateTime(anchor.year, 1, 1), end: DateTime(anchor.year, 12, 31, 23, 59, 59));
  }

  DateTimeRange _currentRange(FinanceProvider provider) {
    switch (_period) {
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

  DateTimeRange? _previousRange(FinanceProvider provider) {
    switch (_period) {
      case ReportPeriod.monthly:
        final prevAnchor = DateTime(_anchorDate.year, _anchorDate.month - 1, 1);
        return provider.monthRange(prevAnchor);
      case ReportPeriod.quarterly:
        final currentQuarterIndex = (_anchorDate.month - 1) ~/ 3;
        var prevQuarterIndex = currentQuarterIndex - 1;
        var prevYear = _anchorDate.year;
        if (prevQuarterIndex < 0) {
          prevQuarterIndex = 3;
          prevYear -= 1;
        }
        final prevQStartMonth = prevQuarterIndex * 3 + 1;
        return DateTimeRange(
          start: DateTime(prevYear, prevQStartMonth, 1),
          end: DateTime(prevYear, prevQStartMonth + 3, 0, 23, 59, 59),
        );
      case ReportPeriod.yearly:
        return DateTimeRange(
          start: DateTime(_anchorDate.year - 1, 1, 1),
          end: DateTime(_anchorDate.year - 1, 12, 31, 23, 59, 59),
        );
      case ReportPeriod.allTime:
        return null;
      case ReportPeriod.custom:
        if (_customRange == null) return null;
        final duration = _customRange!.end.difference(_customRange!.start);
        final prevEnd = _customRange!.start.subtract(const Duration(seconds: 1));
        final prevStart = prevEnd.subtract(duration);
        return DateTimeRange(start: prevStart, end: prevEnd);
    }
  }

  /// Mirrors [_currentLabel] but for whatever [_previousRange] returns, so
  /// the comparison card reads e.g. "vs July 2026" instead of a raw date.
  String? _previousLabel() {
    switch (_period) {
      case ReportPeriod.monthly:
        final prevAnchor = DateTime(_anchorDate.year, _anchorDate.month - 1, 1);
        return DateFormat('MMMM yyyy').format(prevAnchor);
      case ReportPeriod.quarterly:
        final currentQuarterIndex = (_anchorDate.month - 1) ~/ 3;
        var prevQuarterIndex = currentQuarterIndex - 1;
        var prevYear = _anchorDate.year;
        if (prevQuarterIndex < 0) {
          prevQuarterIndex = 3;
          prevYear -= 1;
        }
        return 'Q${prevQuarterIndex + 1} $prevYear';
      case ReportPeriod.yearly:
        return '${_anchorDate.year - 1}';
      case ReportPeriod.allTime:
        return null;
      case ReportPeriod.custom:
        if (_customRange == null) return null;
        final duration = _customRange!.end.difference(_customRange!.start);
        final prevEnd = _customRange!.start.subtract(const Duration(seconds: 1));
        final prevStart = prevEnd.subtract(duration);
        return '${DateFormat('d MMM yyyy').format(prevStart)} - '
            '${DateFormat('d MMM yyyy').format(prevEnd)}';
    }
  }

  TrendGranularity _granularityFor(DateTimeRange range) {
    switch (_period) {
      case ReportPeriod.monthly:
        return TrendGranularity.day;
      case ReportPeriod.quarterly:
      case ReportPeriod.yearly:
        return TrendGranularity.month;
      case ReportPeriod.allTime:
      case ReportPeriod.custom:
        final months =
            (range.end.year - range.start.year) * 12 + (range.end.month - range.start.month);
        return months <= 24 ? TrendGranularity.month : TrendGranularity.year;
    }
  }

  void _step(int direction) {
    setState(() {
      switch (_period) {
        case ReportPeriod.monthly:
          _anchorDate = DateTime(_anchorDate.year, _anchorDate.month + direction, 1);
          break;
        case ReportPeriod.quarterly:
          _anchorDate = DateTime(_anchorDate.year, _anchorDate.month + direction * 3, 1);
          break;
        case ReportPeriod.yearly:
          _anchorDate = DateTime(_anchorDate.year + direction, _anchorDate.month, 1);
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
      initialDateRange:
          _customRange ?? DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now),
    );
    if (picked != null) {
      setState(() {
        _customRange = DateTimeRange(
          start: picked.start,
          end: DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<FinanceProvider>(
      builder: (context, provider, child) {
        final range = _currentRange(provider);
        final label = _currentLabel();
        final summary = provider.summarizeRange(range, label: label);
        final previousRange = _previousRange(provider);
        final comparison = previousRange != null
            ? provider.compareRanges(range, previousRange,
                currentLabel: label, previousLabel: _previousLabel())
            : null;
        final trend = provider.trendForRange(range, _granularityFor(range));

        return SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.padding(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildPeriodSelector(context),
              SizedBox(height: Responsive.spacing(context)),
              _buildRangeNavigator(context),
              SizedBox(height: Responsive.spacing(context)),
              PeriodSummaryCard(summary: summary),
              SizedBox(height: Responsive.spacing(context)),
              if (comparison != null) ...[
                ComparisonCard(comparison: comparison),
                SizedBox(height: Responsive.spacing(context)),
              ],
              PieChartCard(
                categoryTotals: summary.expenseCategoryTotals,
                emptyState: const EmptyStateCard(message: 'No expenses in this period'),
              ),
              SizedBox(height: Responsive.spacing(context)),
              TrendChartCard(trend: trend),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPeriodSelector(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SegmentedButton<ReportPeriod>(
        segments: const [
          ButtonSegment(value: ReportPeriod.monthly, label: Text('Monthly')),
          ButtonSegment(value: ReportPeriod.quarterly, label: Text('Quarterly')),
          ButtonSegment(value: ReportPeriod.yearly, label: Text('Yearly')),
          ButtonSegment(value: ReportPeriod.allTime, label: Text('All-Time')),
          ButtonSegment(value: ReportPeriod.custom, label: Text('Custom')),
        ],
        selected: {_period},
        onSelectionChanged: (selection) {
          setState(() {
            _period = selection.first;
            _anchorDate = DateTime.now();
          });
        },
      ),
    );
  }

  Widget _buildRangeNavigator(BuildContext context) {
    final showChevrons = _period == ReportPeriod.monthly ||
        _period == ReportPeriod.quarterly ||
        _period == ReportPeriod.yearly;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (showChevrons)
          IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _step(-1)),
        Flexible(
          child: Text(
            _currentLabel(),
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
        ),
        if (showChevrons)
          IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => _step(1)),
        if (_period == ReportPeriod.custom)
          TextButton.icon(
            onPressed: _pickCustomRange,
            icon: const Icon(Icons.date_range),
            label: const Text('Pick Range'),
          ),
      ],
    );
  }
}
