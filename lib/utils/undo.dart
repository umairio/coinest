import 'package:flutter/material.dart';

import '../models/edit_log_entry.dart';
import '../providers/finance_provider.dart';
import '../providers/wallet_provider.dart';

/// Reverses a logged change, including what it did to wallet balances.
Future<void> undoEdit(
    FinanceProvider finance, WalletProvider wallets, EditLogEntry entry) async {
  final deltas = await finance.undo(entry);
  for (final wallet in [...wallets.wallets]) {
    final delta = deltas[wallet.id];
    if (delta != null && delta != 0) {
      await wallets.updateBalance(wallet.id, wallet.balance + delta);
    }
  }
}

/// Offers to take back what was just done: the newest [changes] log entries,
/// which are more than one when an edit split a transaction.
void showUndoSnackBar(ScaffoldMessengerState messenger, FinanceProvider finance,
    WalletProvider wallets,
    {int changes = 1}) {
  if (finance.editLog.isEmpty) return;
  final entries = finance.editLog.take(changes).toList();
  final what = changes > 1 ? 'split' : entries.first.action.label.toLowerCase();
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text('Transaction $what'),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 5),
      persist: false,
      action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            for (final entry in entries) {
              await undoEdit(finance, wallets, entry);
            }
          }),
    ));
}
