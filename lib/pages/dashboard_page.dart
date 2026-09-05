import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/finance_provider.dart';
import '../utils/responsive.dart';
import 'widgets/summary_card.dart';
import 'widgets/wallets_card.dart';
import 'widgets/net_worth_row.dart';
import 'widgets/pie_chart_card.dart';
import 'widgets/bar_chart_card.dart';
import 'widgets/analytics_card.dart';
import 'widgets/search_bar_widget.dart';
import 'widgets/recent_transactions_list.dart';
import 'widgets/empty_state_card.dart';

/// Dashboard page showing summary, charts, analytics, search, and recent transactions.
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
    return Consumer<FinanceProvider>(
      builder: (context, financeProvider, child) {
        final currentMonthTransactions = financeProvider.currentMonthTransactions;
        final filteredTransactions = _searchQuery.isEmpty
            ? currentMonthTransactions
            : currentMonthTransactions.where((transaction) {
                final desc = transaction.description.toLowerCase();
                final cat = transaction.category.toLowerCase();
                final amt = transaction.amount.toString();
                return desc.contains(_searchQuery) ||
                    cat.contains(_searchQuery) ||
                    amt.contains(_searchQuery);
              }).toList();
        return SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.padding(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SummaryCard(provider: financeProvider),
              SizedBox(height: Responsive.spacing(context)),
              const WalletsCard(),
              SizedBox(height: Responsive.spacing(context)),
              PieChartCard(
                categoryTotals: financeProvider.categoryTotalsThisMonth,
                emptyState: const EmptyStateCard(
                    message: 'No expenses recorded this month'),
              ),
              SizedBox(height: Responsive.spacing(context)),
              BarChartCard(provider: financeProvider),
              SizedBox(height: Responsive.spacing(context)),
              AnalyticsCard(provider: financeProvider),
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
              RecentTransactionsList(
                transactions: filteredTransactions,
                emptyState: const EmptyStateCard(message: 'No transactions found'),
              ),
              SizedBox(height: Responsive.spacing(context)),
              NetWorthRow(amount: financeProvider.totalNetWorth),
            ],
          ),
        );
      },
    );
  }
}
