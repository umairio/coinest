import 'package:flutter/material.dart';
import 'transaction_record.dart';

enum TrendGranularity { day, month, year }

/// Aggregated totals for an arbitrary date range, covering both income and
/// expense transactions. Used by the Dashboard, History, and Reports screens
/// alike so every period-based view shares one computation.
class PeriodSummary {
  final String label;
  final DateTimeRange range;
  final double income;
  final double expenses;
  final Map<String, double> expenseCategoryTotals;
  final Map<String, double> incomeCategoryTotals;
  final List<TransactionRecord> transactions;

  PeriodSummary({
    required this.label,
    required this.range,
    required this.income,
    required this.expenses,
    required this.expenseCategoryTotals,
    required this.incomeCategoryTotals,
    required this.transactions,
  });

  double get netSavings => income - expenses;

  /// Fraction of income kept as savings, in [0, 1] range (can go negative
  /// if expenses exceed income). Zero income is treated as a 0% rate
  /// rather than dividing by zero.
  double get savingsRate => income == 0 ? 0 : netSavings / income;
}

class PeriodComparison {
  final PeriodSummary current;
  final PeriodSummary previous;

  PeriodComparison({required this.current, required this.previous});

  double get incomeDelta => current.income - previous.income;
  double get expensesDelta => current.expenses - previous.expenses;
  double get netSavingsDelta => current.netSavings - previous.netSavings;

  double? _percentChange(double currentVal, double previousVal) {
    if (previousVal == 0) return null;
    return (currentVal - previousVal) / previousVal;
  }

  double? get incomePercentChange =>
      _percentChange(current.income, previous.income);
  double? get expensesPercentChange =>
      _percentChange(current.expenses, previous.expenses);
  double? get netSavingsPercentChange =>
      _percentChange(current.netSavings, previous.netSavings);
}

/// One bucket of a trend chart (e.g. one day, one month, one year).
class TrendPoint {
  final String label;
  final double income;
  final double expenses;

  TrendPoint(
      {required this.label, required this.income, required this.expenses});

  double get netSavings => income - expenses;
}
