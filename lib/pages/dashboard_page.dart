import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import 'settings_page.dart';
import 'widgets/category_progress_card.dart';
import 'widgets/summary_card.dart';
import 'widgets/wallets_card.dart';
import 'widgets/net_worth_row.dart';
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

  Widget _buildExpenseCategoryProgress(BuildContext context, FinanceProvider provider) {
    final categoryTotals = provider.categoryTotalsThisMonth;
    if (categoryTotals.isEmpty) {
      return const Center(
        child: SizedBox(height: 60, child: Center(child: Text('No expenses recorded this month'))),
      );
    }

    final rows = categoryTotals.entries.map((e) {
      final planned = provider.plannedAmountFor(TransactionType.expense, e.key);
      final ratio = planned <= 0 ? 0.0 : (e.value / planned).clamp(0.0, 1.0);
      return CategoryProgressRow(
        category: e.key,
        amount: e.value,
        ratio: ratio,
        color: AppTheme.errorColor,
        onEdit: () => _editPlanned(context, provider, TransactionType.expense, e.key, planned),
      );
    }).toList();

    return CategoryProgressCard(
      title: 'Expenses This Month',
      rows: rows,
      emptyMessage: 'No expenses recorded this month',
    );
  }

  Widget _buildIncomeCategoryProgress(BuildContext context, FinanceProvider provider) {
    final categoryTotals = provider.incomeCategoryTotalsThisMonth;
    if (categoryTotals.isEmpty) {
      return const Center(
        child: SizedBox(height: 60, child: Center(child: Text('No income recorded this month'))),
      );
    }

    final rows = categoryTotals.entries.map((e) {
      final planned = provider.plannedAmountFor(TransactionType.income, e.key);
      final ratio = planned <= 0 ? 0.0 : (e.value / planned).clamp(0.0, 1.0);
      return CategoryProgressRow(
        category: e.key,
        amount: e.value,
        ratio: ratio,
        color: AppTheme.accentColor,
        onEdit: () => _editPlanned(context, provider, TransactionType.income, e.key, planned),
      );
    }).toList();

    return CategoryProgressCard(
      title: 'Income This Month',
      rows: rows,
      emptyMessage: 'No income recorded this month',
    );
  }

  Future<void> _editPlanned(BuildContext context, FinanceProvider provider, TransactionType type,
      String category, double currentPlanned) async {
    final controller = TextEditingController(text: currentPlanned.toStringAsFixed(0));
    final result = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Edit Planned Amount for $category'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(prefixText: 'Rs. '),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final value = double.tryParse(controller.text.trim());
              Navigator.pop(dialogContext, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != null) {
      await provider.setPlannedAmount(type, category, result);
    }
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Dashboard',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings),
                    tooltip: 'Settings',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => Scaffold(
                          appBar: AppBar(
                            title: const Text('Settings'),
                            backgroundColor: AppTheme.accentColor,
                            foregroundColor: Colors.white,
                          ),
                          body: const SettingsPage(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: Responsive.spacing(context)),
              SummaryCard(provider: financeProvider),
              SizedBox(height: Responsive.spacing(context)),
              const WalletsCard(),
              SizedBox(height: Responsive.spacing(context)),
              _buildExpenseCategoryProgress(context, financeProvider),
              SizedBox(height: Responsive.spacing(context)),
              _buildIncomeCategoryProgress(context, financeProvider),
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
