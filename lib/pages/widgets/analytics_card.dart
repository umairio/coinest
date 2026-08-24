import 'package:flutter/material.dart';
import '../../providers/expense_provider.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';
import 'package:intl/intl.dart';

/// Displays analytics: average per week, per day, most expensive week/day.
class AnalyticsCard extends StatelessWidget {
  final ExpenseProvider provider;
  const AnalyticsCard({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final expenses = provider.expenses;
    if (expenses.isEmpty) {
      return const EmptyStateCard(message: 'No analytics available');
    }
    Map<int, List<double>> weekTotals = {};
    Map<DateTime, double> dayTotals = {};
    int getWeekNumber(DateTime date) {
      final firstDayOfYear = DateTime(date.year, 1, 1);
      final daysOffset = firstDayOfYear.weekday - 1;
      final firstMonday = firstDayOfYear.subtract(Duration(days: daysOffset));
      final diff = date.difference(firstMonday).inDays;
      return (diff / 7).ceil();
    }

    for (var expense in expenses) {
      final weekOfYear = getWeekNumber(expense.date);
      weekTotals.putIfAbsent(weekOfYear, () => []);
      weekTotals[weekOfYear]!.add(expense.amount);
      final day =
          DateTime(expense.date.year, expense.date.month, expense.date.day);
      dayTotals[day] = (dayTotals[day] ?? 0) + expense.amount;
    }
    final totalWeekSum = weekTotals.values
        .fold(0.0, (sum, l) => sum + l.fold(0.0, (a, b) => a + b));
    final avgPerWeek =
        weekTotals.isEmpty ? 0.0 : totalWeekSum / weekTotals.length;
    final totalDaySum = dayTotals.values.fold(0.0, (a, b) => a + b);
    final avgPerDay = dayTotals.isEmpty ? 0.0 : totalDaySum / dayTotals.length;
    int? maxWeek;
    double maxWeekTotal = 0;
    weekTotals.forEach((week, amounts) {
      final total = amounts.fold(0.0, (a, b) => a + b);
      if (total > maxWeekTotal) {
        maxWeekTotal = total;
        maxWeek = week;
      }
    });
    DateTime? maxDay;
    double maxDayTotal = 0;
    dayTotals.forEach((day, total) {
      if (total > maxDayTotal) {
        maxDayTotal = total;
        maxDay = day;
      }
    });
    String weekRange(int weekNum, int year) {
      final firstDay = DateFormat('yyyy-MM-dd').parse('$year-01-01');
      final daysToAdd = (weekNum - 1) * 7 - (firstDay.weekday - 1);
      final weekStart = firstDay.add(Duration(days: daysToAdd));
      final weekEnd = weekStart.add(const Duration(days: 6));
      return '${DateFormat('dd MMM').format(weekStart)} - ${DateFormat('dd MMM').format(weekEnd)}';
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Analytics', style: Theme.of(context).textTheme.titleLarge),
            SizedBox(height: Responsive.smallSpacing(context)),
            AnalyticsRow(label: 'Average per week', value: avgPerWeek),
            AnalyticsRow(label: 'Average per day', value: avgPerDay),
            GestureDetector(
              onTap: maxWeek != null
                  ? () {
                      final year = now.year;
                      final weekDays = List.generate(7, (i) {
                        final firstDay =
                            DateFormat('yyyy-MM-dd').parse('$year-01-01');
                        final daysToAdd =
                            (maxWeek! - 1) * 7 - (firstDay.weekday - 1) + i;
                        return firstDay.add(Duration(days: daysToAdd));
                      });
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Most Expensive Week'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: weekDays.map((d) {
                              final total = dayTotals[d] ?? 0.0;
                              return ListTile(
                                title:
                                    Text(DateFormat('EEE, dd MMM').format(d)),
                                trailing:
                                    Text('Rs. ${total.toStringAsFixed(0)}'),
                              );
                            }).toList(),
                          ),
                        ),
                      );
                    }
                  : null,
              child: AnalyticsRow(
                label: 'Most expensive week',
                value: maxWeekTotal,
                trailing: maxWeek != null ? weekRange(maxWeek!, now.year) : '',
                isLink: true,
              ),
            ),
            GestureDetector(
              onTap: maxDay != null
                  ? () {
                      final dayExpenses = expenses
                          .where((e) =>
                              e.date.year == maxDay!.year &&
                              e.date.month == maxDay!.month &&
                              e.date.day == maxDay!.day)
                          .toList();
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Most Expensive Day'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: dayExpenses
                                .map((e) => ListTile(
                                      title: Text(e.description),
                                      subtitle: Text(e.category),
                                      trailing: Text(
                                          'Rs. ${e.amount.toStringAsFixed(0)}'),
                                    ))
                                .toList(),
                          ),
                        ),
                      );
                    }
                  : null,
              child: AnalyticsRow(
                label: 'Most expensive day',
                value: maxDayTotal,
                trailing: maxDay != null
                    ? DateFormat('EEE, dd MMM').format(maxDay!)
                    : '',
                isLink: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AnalyticsRow extends StatelessWidget {
  final String label;
  final double value;
  final String trailing;
  final bool isLink;
  const AnalyticsRow(
      {super.key,
      required this.label,
      required this.value,
      this.trailing = '',
      this.isLink = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: Responsive.smallSpacing(context)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: isLink ? AppTheme.accentColor : null,
                          decoration: isLink ? TextDecoration.underline : null,
                        ),
                  ),
                  if (isLink)
                    const Icon(Icons.chevron_right,
                        size: 18, color: AppTheme.accentColor),
                ],
              ),
              Text(
                'Rs. ${value.toStringAsFixed(0)}',
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          if (trailing.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2.0),
              child: Text(
                trailing,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.accentColor, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }
}

class EmptyStateCard extends StatelessWidget {
  final String message;
  const EmptyStateCard({super.key, required this.message});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(Responsive.padding(context)),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.account_balance_wallet,
                size: Responsive.iconSize(context) * 2,
                color: AppTheme.accentColor,
              ),
              SizedBox(height: Responsive.spacing(context)),
              Text(
                message,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
