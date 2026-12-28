import 'dart:io';

import 'package:coinest/models/edit_log_entry.dart';
import 'package:coinest/models/transaction_record.dart';
import 'package:coinest/models/transaction_type.dart';
import 'package:coinest/providers/finance_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<FinanceProvider> open() async {
  final finance = FinanceProvider(await SharedPreferences.getInstance());
  while (finance.isLoading) {
    await Future<void>.delayed(const Duration(milliseconds: 5));
  }
  return finance;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FinanceProvider finance;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    final dir = await Directory.systemTemp.createTemp('undo_cases');
    await databaseFactory.setDatabasesPath(dir.path);
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    finance = await open();
    await finance.clearAllData();
  });

  Future<TransactionRecord> add(
      {TransactionType type = TransactionType.expense,
      double amount = 100,
      String? wallet = 'bank',
      bool cash = true,
      String? contact}) async {
    await finance.addTransaction(
        type: type,
        category: contact == null ? 'Food' : 'Debt Given',
        amount: amount,
        date: DateTime(2026, 3, 1),
        description: 'x',
        walletId: wallet,
        countsAsCash: cash,
        contact: contact);
    return finance.editLog.first.after!;
  }

  EditLogEntry newest() => finance.editLog.first;

  test('undoing an add removes it and gives the money back', () async {
    await add();
    expect(await finance.undo(newest()), {'bank': 100.0});
    expect(finance.allTransactions, isEmpty);
  });

  test('income moves the wallet the other way', () async {
    await add(type: TransactionType.income);
    expect(await finance.undo(newest()), {'bank': -100.0});
  });

  test('moving between wallets is reversed on both', () async {
    final t = await add();
    await finance.updateTransaction(t.copyWith(walletId: 'jazz', amount: 70));
    expect(await finance.undo(newest()), {'jazz': 70.0, 'bank': -100.0});
  });

  test('changing expense to income is reversed', () async {
    final t = await add();
    await finance.updateTransaction(t.copyWith(type: TransactionType.income));
    expect(await finance.undo(newest()), {'bank': -200.0});
  });

  test('cash in hand and non-cash entries touch no wallet', () async {
    await add(wallet: null);
    expect(await finance.undo(newest()), isEmpty);
    await add(cash: false, contact: 'Ali');
    expect(await finance.undo(newest()), isEmpty);
    expect(finance.ledgerTransactions, isEmpty);
  });

  test('a deleted debt comes back to the ledger', () async {
    final t = await add(contact: 'Ali', cash: false);
    await finance.deleteTransaction(t.id);
    await finance.undo(newest());
    expect(finance.ledgerContacts, ['Ali']);
  });

  test('changes unwind one after another', () async {
    final t = await add();
    await finance.updateTransaction(t.copyWith(amount: 200));
    await finance.deleteTransaction(t.id);
    final [delete, edit, addition] = finance.editLog;
    expect(finance.canUndo(edit), isFalse);
    expect(finance.canUndo(addition), isFalse);
    await finance.undo(delete);
    await finance.undo(finance.editLog[1]);
    await finance.undo(finance.editLog[2]);
    expect(finance.allTransactions, isEmpty);
  });

  test('can still undo after a restart', () async {
    final t = await add(amount: 99.5);
    await finance.updateTransaction(t.copyWith(amount: 12.25));
    finance = await open();
    expect(finance.canUndo(newest()), isTrue);
    await finance.undo(newest());
    expect(finance.allTransactions.single.amount, 99.5);
  });

  test('tapping Undo twice at once moves the wallet once', () async {
    await add();
    final entry = newest();
    final results =
        await Future.wait([finance.undo(entry), finance.undo(entry)]);
    expect(results.where((r) => r.isNotEmpty), hasLength(1));
  });

  test('an old Undo button does nothing after all data is cleared', () async {
    final t = await add();
    await finance.deleteTransaction(t.id);
    final deletion = newest();
    await finance.clearAllData();
    expect(await finance.undo(deletion), isEmpty);
    expect(finance.allTransactions, isEmpty);
  });

  test('an already undone change cannot be undone by a stale button', () async {
    final t = await add();
    await finance.updateTransaction(t); // saved with nothing changed
    final entry = newest();
    await finance.undo(entry);
    expect(finance.canUndo(entry), isFalse);
  });

  test('keeps the last 100 changes', () async {
    for (var i = 0; i < 103; i++) {
      await add();
    }
    expect(finance.editLog, hasLength(100));
  });
}
