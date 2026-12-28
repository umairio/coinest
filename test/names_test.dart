import 'dart:io';

import 'package:coinest/main.dart';
import 'package:coinest/models/transaction_type.dart';
import 'package:coinest/providers/finance_provider.dart';
import 'package:coinest/providers/wallet_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('names: search, detail, rename, suggestions', (tester) async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    late FinanceProvider finance;
    late WalletProvider wallets;
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('names');
      await databaseFactory.setDatabasesPath(dir.path);
      finance = FinanceProvider(await SharedPreferences.getInstance());
      wallets = WalletProvider();
      while (finance.isLoading || wallets.isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      for (final (name, amount, month) in [
        ('fiery chicken', 500.0, 1),
        ('Fiery  Chicken ', 700.0, 3),
        ('fiery', 300.0, 3),
        ('fiery chcken', 100.0, 4),
        ('milk', 200.0, 4),
      ]) {
        await finance.addTransaction(
            type: TransactionType.expense,
            category: 'Food',
            amount: amount,
            date: DateTime(2026, month, 5),
            description: name);
      }
    });
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider.value(value: finance),
      ChangeNotifierProvider.value(value: wallets),
    ], child: const MyApp()));
    await settle();

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder.last);
      await tester.tap(finder.last);
      await settle();
    }

    await tap(find.text('Reports'));
    await tap(find.text('Names'));
    await tap(find.text('All-Time'));
    await tap(find.text('Category'));
    // All-time has the graph and the grid; a month there opens by itself.
    await tap(find.byKey(const ValueKey('grid-2026-3')));
    expect(find.text('March 2026'), findsOneWidget);
    await tap(find.text('All-Time'));
    await tap(find.text('Names'));
    await tester.enterText(
        find.widgetWithIcon(TextField, Icons.search), 'fiery');
    await settle();
    expect(find.text('All "fiery": 4 times'), findsOneWidget);

    // Case and spacing do not split a name.
    expect(find.text('milk'), findsNothing);
    expect(find.textContaining('2 times'), findsOneWidget);

    await tap(find.text('All "fiery": 4 times'));
    expect(find.text('Rs. 1,600'), findsOneWidget);
    expect(find.text('Every month'), findsOneWidget);
    await tap(find.byKey(const ValueKey('grid-2026-3')));
    expect(find.textContaining('2 times  ·  Rs. 1,000'), findsOneWidget);

    // Fix the misspelling from its own page, then take it back.
    await tap(find.text('fiery chcken'));
    await tap(find.byTooltip('Rename or merge'));
    await tester.enterText(
        find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(TextField)),
        'fiery chicken');
    await tap(find.text('Rename'));
    int exact() => finance.allTransactions
        .where((t) => t.description == 'fiery chicken')
        .length;
    expect(exact(), 2);
    expect(find.textContaining('3 times, '), findsOneWidget);
    await tap(find.text('Undo'));
    expect(exact(), 1);

    await tester.pageBack();
    await settle();
    await tester.pageBack();
    await settle();
    await tap(find.text('Add'));
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Description (optional)'), 'fie');
    await settle();
    await tap(find.widgetWithText(ActionChip, 'fiery'));
    expect(
        tester
            .widget<TextFormField>(
                find.widgetWithText(TextFormField, 'Description (optional)'))
            .controller!
            .text,
        'fiery');

    // A picked week or month limits everything to it, day by day.
    final now = DateTime.now();
    await tester.runAsync(() => finance.addTransaction(
        type: TransactionType.expense,
        category: 'Food',
        amount: 900,
        date: now,
        description: 'fiery'));
    await tap(find.text('Reports'));
    for (final period in ['Monthly', 'Weekly']) {
      await tap(find.text(period));
      await tap(find.byType(TextField));
      await tester.enterText(
          find.widgetWithIcon(TextField, Icons.search), 'fiery');
      await settle();
      await tap(find.textContaining('All "fiery": '));
      expect(find.text('Every day'), findsOneWidget);
      expect(find.text('Every month'), findsNothing);
      expect(
          find.byKey(ValueKey('day-${now.month}-${now.day}')), findsOneWidget);
      expect(find.text('Rs. 900'), findsWidgets);
      await tap(find.text('All time'));
      expect(find.text('Every month'), findsOneWidget);
      await tester.pageBack();
      await settle();
    }

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
