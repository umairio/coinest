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

/// Offers to take back the change that was just made.
void showUndoSnackBar(ScaffoldMessengerState messenger, FinanceProvider finance,
    WalletProvider wallets) {
  if (finance.editLog.isEmpty) return;
  final entry = finance.editLog.first;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text('Transaction ${entry.action.label.toLowerCase()}'),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 5),
      persist: false,
      action: SnackBarAction(
          label: 'Undo', onPressed: () => undoEdit(finance, wallets, entry)),
    ));
}
