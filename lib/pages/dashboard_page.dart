import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/responsive.dart';
import 'widgets/summary_card.dart';
import 'widgets/pie_chart_card.dart';
import 'widgets/bar_chart_card.dart';
import 'widgets/line_chart_card.dart';
import 'widgets/analytics_card.dart' hide EmptyStateCard;
import 'widgets/search_bar_widget.dart';
import 'widgets/recent_expenses_list.dart';
import 'widgets/empty_state_card.dart';

/// Dashboard page showing summary, charts, analytics, search, and recent expenses.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ExpenseProvider>(
      builder: (context, expenseProvider, child) {
        final filteredExpenses = _searchQuery.isEmpty
            ? expenseProvider.expenses
            : expenseProvider.expenses.where((expense) {
                final desc = expense.description.toLowerCase();
                final cat = expense.category.toLowerCase();
                final amt = expense.amount.toString();
                return desc.contains(_searchQuery) ||
                    cat.contains(_searchQuery) ||
                    amt.contains(_searchQuery);
              }).toList();
        return SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.padding(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SummaryCard(provider: expenseProvider),
              SizedBox(height: Responsive.spacing(context)),
              PieChartCard(
                categoryTotals: expenseProvider.categoryTotals,
                emptyState: const EmptyStateCard(
                    message: 'No expenses recorded this month'),
              ),
              SizedBox(height: Responsive.spacing(context)),
              BarChartCard(provider: expenseProvider),
              SizedBox(height: Responsive.spacing(context)),
              LineChartCard(provider: expenseProvider),
              SizedBox(height: Responsive.spacing(context)),
              AnalyticsCard(provider: expenseProvider),
              SizedBox(height: Responsive.spacing(context)),
              SearchBarWidget(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value.trim().toLowerCase();
                  });
                },
              ),
              SizedBox(height: Responsive.smallSpacing(context)),
              RecentExpensesList(
                expenses: filteredExpenses,
                emptyState: const EmptyStateCard(message: 'No expenses found'),
              ),
            ],
          ),
        );
      },
    );
  }
}
