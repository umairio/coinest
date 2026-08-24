import 'package:flutter/material.dart';
import '../../models/expense.dart';
import '../../utils/responsive.dart';
import '../../utils/theme.dart';

/// Displays the recent expenses list or an empty state if none.
class RecentExpensesList extends StatelessWidget {
  final List<Expense> expenses;
  final Widget emptyState;
  const RecentExpensesList(
      {super.key, required this.expenses, required this.emptyState});

  @override
  Widget build(BuildContext context) {
    if (expenses.isEmpty) {
      return emptyState;
    }
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(Responsive.padding(context)),
            child: Text(
              'Recent Expenses',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: expenses.length,
            itemBuilder: (context, index) {
              final expense = expenses[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.accentColor,
                  child: Text(
                    expense.category[0],
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: Responsive.body(context),
                    ),
                  ),
                ),
                title: Text(
                  expense.description,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                subtitle: Text(
                  expense.formattedDate,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                trailing: Text(
                  expense.formattedAmount,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppTheme.accentColor,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
