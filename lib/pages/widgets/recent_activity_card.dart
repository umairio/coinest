import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/transaction_record.dart';
import '../../utils/theme.dart';

const _icons = {
  'Food': Icons.restaurant_rounded,
  'Home': Icons.home_rounded,
  'Fuel': Icons.local_gas_station_rounded,
  'Leisure': Icons.sports_esports_rounded,
  'Personal': Icons.person_rounded,
  'Electronics': Icons.devices_rounded,
  'Bike': Icons.two_wheeler_rounded,
  'Sadqa': Icons.volunteer_activism_rounded,
  'Mobile': Icons.smartphone_rounded,
  'Utilities': Icons.bolt_rounded,
  'Cloths': Icons.checkroom_rounded,
  'Travel': Icons.flight_rounded,
  'Meds': Icons.medication_rounded,
  'Education': Icons.school_rounded,
  'Salary': Icons.paid_rounded,
  'Eidi': Icons.redeem_rounded,
};

/// The latest few transactions, each with a round category icon.
class RecentActivityCard extends StatelessWidget {
  const RecentActivityCard(
      {super.key, required this.transactions, required this.onTap});

  final List<TransactionRecord> transactions;
  final ValueChanged<TransactionRecord> onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, t) in transactions.indexed) ...[
            if (i > 0) const Divider(height: 1, indent: 68),
            _row(t),
          ],
        ],
      ),
    );
  }

  Widget _row(TransactionRecord t) {
    final tone = t.isIncome ? AppTheme.incomeColor : AppTheme.errorColor;
    return ListTile(
      onTap: () => onTap(t),
      leading: CircleAvatar(
        backgroundColor: tone.withValues(alpha: 0.18),
        child: Icon(_icons[t.category] ?? Icons.category_rounded,
            color: tone, size: 20),
      ),
      title: Text(
        t.description.isEmpty ? t.category : t.description,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 15, color: AppTheme.textColor),
      ),
      subtitle: Text(
        DateFormat('d MMM').format(t.date),
        style: TextStyle(fontSize: 12, color: AppTheme.mutedTextColor),
      ),
      trailing: Text(
        t.signedFormattedAmount,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: t.isIncome ? AppTheme.incomeColor : AppTheme.errorColor,
        ),
      ),
    );
  }
}
