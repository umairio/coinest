import 'dart:io';

import 'package:coinest/models/transaction_type.dart';
import 'package:coinest/pages/ledger_page.dart';
import 'package:coinest/providers/finance_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('ledger can be sorted by who owes', (tester) async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    late FinanceProvider finance;
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('ledger');
      await databaseFactory.setDatabasesPath(dir.path);
      finance = FinanceProvider(await SharedPreferences.getInstance());
      while (finance.isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      for (final (name, type, category, amount) in [
        ('Amir', TransactionType.income, 'Debt taken', 900.0),
        ('Bina', TransactionType.expense, 'Debt Given', 100.0),
        ('Chand', TransactionType.expense, 'Debt Given', 500.0),
        ('Dani', TransactionType.expense, 'Debt Given', 50.0),
        ('Dani', TransactionType.income, 'Debt back', 50.0),
      ]) {
        await finance.addTransaction(
            type: type,
            category: category,
            amount: amount,
            date: DateTime(2026),
            description: '',
            contact: name);
      }
    });
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: finance, child: const MaterialApp(home: LedgerPage())));
    await tester.pumpAndSettle();

    List<String> order() {
      final names = ['Amir', 'Bina', 'Chand', 'Dani'];
      double top(String n) => tester.getTopLeft(find.text(n)).dy;
      return names..sort((a, b) => top(a).compareTo(top(b)));
    }

    expect(order(), ['Chand', 'Bina', 'Amir', 'Dani']);
    await tester.tap(find.widgetWithText(ChoiceChip, 'You owe'));
    await tester.pumpAndSettle();
    expect(order(), ['Amir', 'Chand', 'Bina', 'Dani']);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Name'));
    await tester.pumpAndSettle();
    expect(order(), ['Amir', 'Bina', 'Chand', 'Dani']);
  });
}
