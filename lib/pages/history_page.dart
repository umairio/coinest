import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/expense_provider.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import 'monthly_expenses_screen.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ExpenseProvider>(
      builder: (context, provider, child) {
        final monthlyData = provider.getMonthlyHistory();

        if (monthlyData.isEmpty) {
          return _buildEmptyState(context);
        }

        return ListView.builder(
          padding: EdgeInsets.all(Responsive.padding(context)),
          itemCount: monthlyData.length,
          itemBuilder: (context, index) {
            final data = monthlyData[index];
            final monthYear = DateFormat('MMMM yyyy').format(data.date);
            final monthExpenses = provider.getExpensesForMonth(data.date);

            return Card(
              margin: EdgeInsets.only(bottom: Responsive.spacing(context)),
              child: ExpansionTile(
                title: Text(
                  monthYear,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                children: [
                  Padding(
                    padding: EdgeInsets.all(Responsive.padding(context)),
                    child: Column(
                      children: [
                        _buildSummaryRow(
                          context,
                          'Monthly Income',
                          data.income,
                          isIncome: true,
                        ),
                        _buildSummaryRow(
                          context,
                          'Total Expenses',
                          data.expenses,
                          isExpense: true,
                        ),
                        const Divider(color: AppTheme.accentColor),
                        _buildSummaryRow(
                          context,
                          'Remaining Budget',
                          data.remaining,
                          isRemaining: true,
                        ),
                        SizedBox(height: Responsive.spacing(context)),
                        _buildCategoryBreakdown(context, data.categoryTotals),
                        SizedBox(height: Responsive.spacing(context)),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => MonthlyExpensesScreen(
                                    monthYear: monthYear,
                                    expenses: monthExpenses,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.list_alt),
                            label: const Text('View All Expenses'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.accentColor,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(
                                vertical: Responsive.padding(context),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSummaryRow(
    BuildContext context,
    String label,
    double amount, {
    bool isIncome = false,
    bool isExpense = false,
    bool isRemaining = false,
  }) {
    Color amountColor = AppTheme.textColor;
    if (isIncome) amountColor = Colors.green;
    if (isExpense) amountColor = AppTheme.accentColor;
    if (isRemaining) {
      amountColor = amount >= 0 ? Colors.green : AppTheme.errorColor;
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: Responsive.smallSpacing(context)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          Text(
            NumberFormat.currency(
              symbol: 'Rs. ',
              locale: 'en_PK',
              decimalDigits: 0,
            ).format(amount),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: amountColor,
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBreakdown(
    BuildContext context,
    Map<String, double> categoryTotals,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Category Breakdown',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        SizedBox(height: Responsive.smallSpacing(context)),
        ...categoryTotals.entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  entry.key,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  NumberFormat.currency(
                    symbol: 'Rs. ',
                    locale: 'en_PK',
                    decimalDigits: 0,
                  ).format(entry.value),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.accentColor,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: Responsive.iconSize(context) * 2,
            color: AppTheme.accentColor,
          ),
          SizedBox(height: Responsive.spacing(context)),
          Text(
            'No historical data available',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          SizedBox(height: Responsive.smallSpacing(context)),
          Text(
            'Start adding expenses to see your history',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}
