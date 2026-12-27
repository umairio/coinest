import 'package:flutter/material.dart';

import '../../models/transaction_record.dart';
import 'transaction_tile.dart';

/// The latest few transactions, in the same columns as History.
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
            if (i > 0) const Divider(height: 1, indent: 18, endIndent: 18),
            TransactionTile(transaction: t, onTap: () => onTap(t)),
          ],
        ],
      ),
    );
  }
}
