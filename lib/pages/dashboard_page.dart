import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/transaction_type.dart';
import '../providers/finance_provider.dart';
import '../utils/responsive.dart';
import '../utils/theme.dart';
import 'widgets/category_progress_card.dart';
import 'add_transaction_page.dart';
import 'widgets/balance_card.dart';
import 'widgets/money_flow_chart.dart';
import 'widgets/recent_activity_card.dart';
import 'widgets/spending_calendar.dart';
import 'widgets/wallets_card.dart';

/// Home screen: balance, shortcuts, money in and out, wallets, latest
/// transactions and this month's categories.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  /// Room left at the top for the floating header.
  static const headerHeight = 80.0;
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Widget _buildExpenseCategoryProgress(
      BuildContext context, FinanceProvider provider) {
    final categoryTotals = provider.categoryTotalsThisMonth;
    if (categoryTotals.isEmpty) {
      return const Center(
        child: SizedBox(
            height: 60,
            child: Center(child: Text('No expenses recorded this month'))),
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
        onEdit: () => _editPlanned(
            context, provider, TransactionType.expense, e.key, planned),
      );
    }).toList();

    return CategoryProgressCard(
      title: 'Expenses This Month',
      rows: rows,
      emptyMessage: 'No expenses recorded this month',
    );
  }

  Widget _buildIncomeCategoryProgress(
      BuildContext context, FinanceProvider provider) {
    final categoryTotals = provider.incomeCategoryTotalsThisMonth;
    if (categoryTotals.isEmpty) {
      return const Center(
        child: SizedBox(
            height: 60,
            child: Center(child: Text('No income recorded this month'))),
      );
    }

    final rows = categoryTotals.entries.map((e) {
      final planned = provider.plannedAmountFor(TransactionType.income, e.key);
      final ratio = planned <= 0 ? 0.0 : (e.value / planned).clamp(0.0, 1.0);
      return CategoryProgressRow(
        category: e.key,
        amount: e.value,
        ratio: ratio,
        color: AppTheme.incomeColor,
        onEdit: () => _editPlanned(
            context, provider, TransactionType.income, e.key, planned),
      );
    }).toList();

    return CategoryProgressCard(
      title: 'Income This Month',
      rows: rows,
      emptyMessage: 'No income recorded this month',
    );
  }

  Future<void> _editPlanned(BuildContext context, FinanceProvider provider,
      TransactionType type, String category, double currentPlanned) async {
    final controller =
        TextEditingController(text: currentPlanned.toStringAsFixed(0));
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
        final months = financeProvider
            .getMonthlyHistory()
            .take(6)
            .toList()
            .reversed
            .toList();
        final recent = [...financeProvider.allTransactions]
          ..sort((a, b) => b.date.compareTo(a.date));

        return SingleChildScrollView(
          padding: EdgeInsets.all(Responsive.padding(context)) +
              EdgeInsets.only(
                  top: DashboardPage.headerHeight,
                  bottom: MediaQuery.paddingOf(context).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BalanceCard(provider: financeProvider),
              SizedBox(height: Responsive.spacing(context)),
              if (months.length > 1) ...[
                MoneyFlowChart(months: months),
                SizedBox(height: Responsive.spacing(context)),
              ],
              SpendingCalendar(transactions: financeProvider.allTransactions),
              SizedBox(height: Responsive.spacing(context)),
              const WalletsCard(),
              SizedBox(height: Responsive.spacing(context)),
              if (recent.isNotEmpty) ...[
                RecentActivityCard(
                  transactions: recent.take(4).toList(),
                  onTap: (t) => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          AddTransactionPage(existingTransaction: t),
                    ),
                  ),
                ),
                SizedBox(height: Responsive.spacing(context)),
              ],
              _buildExpenseCategoryProgress(context, financeProvider),
              SizedBox(height: Responsive.spacing(context)),
              _buildIncomeCategoryProgress(context, financeProvider),
              SizedBox(height: Responsive.spacing(context)),
            ],
          ),
        );
      },
    );
  }
}
