import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:coinest/models/transaction_record.dart';
import 'package:coinest/models/transaction_type.dart';
import 'package:coinest/models/wallet.dart';
import 'package:coinest/services/backup_service.dart';
import 'package:coinest/services/database_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final db = DatabaseHelper.instance;
  final backup = BackupService();
  late Directory temp;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    temp = await Directory.systemTemp.createTemp('backup_');
    await databaseFactory.setDatabasesPath(temp.path);
  });

  tearDownAll(() async {
    await (await db.database).close();
    await temp.delete(recursive: true);
  });

  test('backup, wipe and restore gives the same data', () async {
    SharedPreferences.setMockInitialValues({
      'budget_expense_categories': '{"Food":5000.0}',
      'budget_income_categories': '{"Salary":100.0}',
      'custom_expense_categories': ['Unused category'],
      'custom_income_categories': ['Gift'],
      'notifications_enabled': true,
    });
    final prefs = await SharedPreferences.getInstance();
    await db.insertWallet(Wallet(
        id: 'custom', name: 'My bank', balance: 1234.5, sortOrder: 9));
    await db.insertTransaction(TransactionRecord(
      id: 'a',
      type: TransactionType.expense,
      category: 'Debt Given',
      amount: 500,
      date: DateTime(2026, 1, 2, 3, 4),
      description: 'comma, "quote"\nsecond line',
      contact: 'Someone',
      countsAsCash: false,
      walletId: 'custom',
    ));
    final before = await backup.createBackup(prefs);

    // Same state as cleared app data: fresh wallets and no preferences.
    await db.replaceAll([], [
      Wallet(id: 'fresh', name: 'Fresh', balance: 0, sortOrder: 0),
    ]);
    await prefs.clear();

    await backup.restoreBackup(before, prefs);

    expect(jsonDecode(await backup.createBackup(prefs)), jsonDecode(before));
    expect((await db.getTransactionById('a'))!.walletId, 'custom');
  });

  test('a bad file leaves current data unchanged', () async {
    final prefs = await SharedPreferences.getInstance();
    final before = await backup.createBackup(prefs);
    final damaged = jsonDecode(before) as Map<String, dynamic>;
    (damaged['wallets'] as List).add({'id': 'no other fields'});

    for (final source in ['not json', '{}', jsonEncode(damaged)]) {
      await expectLater(
          backup.restoreBackup(source, prefs), throwsFormatException);
    }

    expect(await backup.createBackup(prefs), before);
  });
}
