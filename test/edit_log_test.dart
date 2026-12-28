import 'dart:io';

import 'package:coinest/models/edit_log_entry.dart';
import 'package:coinest/models/transaction_type.dart';
import 'package:coinest/providers/finance_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('edits are logged and can be undone, with their wallet effect',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    final dir = await Directory.systemTemp.createTemp('editlog');
    await databaseFactory.setDatabasesPath(dir.path);
    SharedPreferences.setMockInitialValues({});
    final finance = FinanceProvider(await SharedPreferences.getInstance());
    while (finance.isLoading) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    await finance.addTransaction(
        type: TransactionType.expense,
        category: 'Food',
        amount: 500,
        date: DateTime(2026, 3, 1),
        description: 'Lunch',
        walletId: 'bank');
    final original = finance.allTransactions.single;
    // The slip the log exists for: an extra zero.
    await finance.updateTransaction(original.copyWith(amount: 5000));
    final edit = finance.editLog.first;
    final add = finance.editLog.last;
    expect(edit.action, EditAction.edited);
    // The add cannot be undone over a later edit.
    expect(finance.canUndo(add), isFalse);

    expect(await finance.undo(edit), {'bank': 4500.0});
    expect(finance.allTransactions.single.amount, 500);
    expect(finance.editLog.first.undone, isTrue);

    await finance.deleteTransaction(original.id);
    expect(await finance.undo(finance.editLog.first), {'bank': -500.0});
    expect(finance.allTransactions.single.id, original.id);

    // Survives a restart.
    final again = FinanceProvider(await SharedPreferences.getInstance());
    while (again.isLoading) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(again.editLog.length, finance.editLog.length);

    await finance.clearAllData();
    expect(finance.editLog, isEmpty);
  });
}
