import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/edit_log_entry.dart';
import '../models/transaction_record.dart';
import '../providers/finance_provider.dart';
import '../providers/wallet_provider.dart';
import '../utils/theme.dart';
import '../utils/undo.dart';

/// What was added, edited and deleted, newest first, each with an Undo.
class EditLogPage extends StatelessWidget {
  const EditLogPage({super.key});

  static final _money =
      NumberFormat.currency(symbol: 'Rs. ', locale: 'en_PK', decimalDigits: 0);

  static String _amount(TransactionRecord t) =>
      '${t.isIncome ? '+' : '-'}${_money.format(t.amount)}';

  /// What changed: each edited field as "old → new".
  static String _describe(EditLogEntry entry) {
    final before = entry.before, after = entry.after;
    if (before == null || after == null) {
      final t = entry.subject;
      return [_amount(t), if (t.description.isNotEmpty) t.description]
          .join('  ·  ');
    }
    String day(TransactionRecord t) => DateFormat('d MMM yy').format(t.date);
    final changes = [
      if (_amount(before) != _amount(after))
        '${_amount(before)} → ${_amount(after)}',
      if (before.category != after.category)
        '${before.category} → ${after.category}',
      if (before.description != after.description)
        '"${before.description}" → "${after.description}"',
      if (day(before) != day(after)) '${day(before)} → ${day(after)}',
      if (before.walletId != after.walletId) 'Wallet changed',
      if (before.contact != after.contact) 'Contact changed',
    ];
    return changes.isEmpty ? _amount(after) : changes.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final finance = context.watch<FinanceProvider>();
    final wallets = context.read<WalletProvider>();
    final entries = finance.editLog;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit log'), centerTitle: false),
      body: entries.isEmpty
          ? Center(child: Text('No changes yet', style: text.bodySmall))
          : ListView.separated(
              itemCount: entries.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final entry = entries[index];
                final (icon, color) = switch (entry.action) {
                  EditAction.added => (Icons.add_rounded, AppTheme.incomeColor),
                  EditAction.edited => (
                      Icons.edit_rounded,
                      AppTheme.accentColor
                    ),
                  EditAction.deleted => (
                      Icons.delete_outline_rounded,
                      AppTheme.errorColor
                    ),
                };
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: color.withValues(alpha: 0.18),
                    child: Icon(icon, color: color, size: 20),
                  ),
                  title: Text(
                      '${entry.action.label}  ·  ${entry.subject.category}',
                      style: text.titleSmall),
                  subtitle: Text(
                      '${_describe(entry)}\n'
                      '${DateFormat('d MMM, h:mm a').format(entry.at)}',
                      style: text.bodySmall),
                  trailing: entry.undone
                      ? Text('Undone', style: text.bodySmall)
                      : TextButton(
                          // Off once the transaction has changed again.
                          onPressed: finance.canUndo(entry)
                              ? () => undoEdit(finance, wallets, entry)
                              : null,
                          child: const Text('Undo'),
                        ),
                );
              },
            ),
    );
  }
}
