import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/monthly_trend_point.dart';
import '../models/transaction_record.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import 'transactions_list_screen.dart';
import 'widgets/category_progress_card.dart';
import 'widgets/month_bar_chart.dart';
import 'widgets/monthly_trend_charts.dart';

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
  bool _netSavingsHidden = false;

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

  void _step(int direction) {
    setState(() {
      switch (_period) {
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
        final showTrends = _period != ReportPeriod.monthly;
        final trendPoints = showTrends
            ? provider.monthlyTrendForRange(range)
            : const <MonthlyTrendPoint>[];

        return SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.padding(context)) +
              EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildPeriodSelector(context),
              SizedBox(height: Responsive.spacing(context)),
              _buildRangeNavigator(context),
              SizedBox(height: Responsive.spacing(context)),
              if (_period == ReportPeriod.monthly) ...[
                MonthBarChart(
                  history: provider.getMonthlyHistory(),
                  selected: _anchorDate,
                  onSelected: (month) => setState(() => _anchorDate = month),
                ),
                SizedBox(height: Responsive.spacing(context)),
              ],
              _buildIncomeCategoryProgress(context, summary),
              SizedBox(height: Responsive.spacing(context)),
              _buildExpenseCategoryProgress(context, summary),
              SizedBox(height: Responsive.spacing(context)),
              _buildNetSavingsCard(context, summary),
              if (showTrends) ...[
                SizedBox(height: Responsive.spacing(context)),
                SavingsTrendCard(points: trendPoints),
                SizedBox(height: Responsive.spacing(context)),
                BalanceTrendCard(points: trendPoints),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildPeriodSelector(BuildContext context) {
    const periods = [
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
    final showChevrons = _period == ReportPeriod.monthly ||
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
        onTap: () => _openCategoryTransactions(
            context, summary, e.key, TransactionType.expense),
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
        onTap: () => _openCategoryTransactions(
            context, summary, e.key, TransactionType.income),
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

  void _openCategoryTransactions(BuildContext context, dynamic summary,
      String category, TransactionType type) {
    final transactions = (summary.transactions as List)
        .cast<TransactionRecord>()
        .where((t) => t.category == category && t.type == type)
        .toList();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TransactionsListScreen(
          periodLabel: '$category - ${summary.label}',
          transactions: transactions,
        ),
      ),
    );
  }

  Widget _buildNetSavingsCard(BuildContext context, dynamic summary) {
    final netSavings = summary.netSavings as double;
    final color = netSavings >= 0 ? AppTheme.incomeColor : AppTheme.errorColor;
    final currency = NumberFormat.currency(
        symbol: 'Rs. ', locale: 'en_PK', decimalDigits: 0);
    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Net Savings', style: Theme.of(context).textTheme.titleMedium),
            Row(
              children: [
                Text(
                  _netSavingsHidden ? currency.format(netSavings) : '*****',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                SizedBox(width: Responsive.smallSpacing(context)),
                InkWell(
                  onTap: () =>
                      setState(() => _netSavingsHidden = !_netSavingsHidden),
                  child: Icon(
                    _netSavingsHidden ? Icons.visibility_off : Icons.visibility,
                    size: Responsive.iconSize(context) * 0.8,
                    color: AppTheme.textColor.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
