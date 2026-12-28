import 'dart:io';

import 'package:coinest/main.dart';
import 'package:coinest/pages/widgets/app_bottom_navigation.dart';
import 'package:coinest/pages/widgets/transaction_tile.dart';
import 'package:coinest/providers/finance_provider.dart';
import 'package:coinest/providers/wallet_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('split a payment, then undo from the popup and the log',
      (tester) async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    tester.view.physicalSize = const Size(600, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    late FinanceProvider finance;
    late WalletProvider wallets;

    // Not pumpAndSettle: the Save button spins while real database work is
    // pending, and that only advances inside runAsync.
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await settle();
      await tester.tap(finder);
      await settle();
    }

    double balance(String name) =>
        wallets.wallets.firstWhere((w) => w.name == name).balance;

    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('split_ui');
      await databaseFactory.setDatabasesPath(dir.path);
      finance = FinanceProvider(await SharedPreferences.getInstance());
      wallets = WalletProvider();
      while (finance.isLoading || wallets.isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      for (final w in wallets.wallets) {
        await wallets.updateBalance(w.id, 5000);
      }
    });
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider.value(value: finance),
      ChangeNotifierProvider.value(value: wallets),
    ], child: const MyApp()));
    await settle();

    Finder tab(String name) => find.descendant(
        of: find.byType(AppBottomNavigation), matching: find.text(name));
    Finder amount(String wallet) =>
        find.byKey(ValueKey('split-amount-$wallet'));
    final save = find.widgetWithText(ElevatedButton, 'Add Expense');

    await tap(tab('Add'));
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount'), '1000');
    await tap(find.byType(DropdownButtonFormField<String>));
    await tap(find.text('Food').last);
    await tap(find.text('Split across wallets'));

    // One wallet is not a split.
    await tap(find.byKey(const ValueKey('split-chip-JazzCash')));
    await tester.enterText(amount('JazzCash'), '600');
    await tap(save);
    expect(find.text('Pick at least two wallets'), findsOneWidget);

    // Parts that fall short are refused.
    await tap(find.byKey(const ValueKey('split-chip-CIH')));
    await tester.enterText(amount('CIH'), '300');
    await settle();
    await tap(save);
    expect(find.text('The parts must add up to the amount'), findsOneWidget);
    expect(finance.allTransactions, isEmpty);

    await tester.enterText(amount('CIH'), '400');
    await settle();
    // The complaint goes once the parts are right.
    expect(find.text('The parts must add up to the amount'), findsNothing);
    expect(find.text('Remaining: 0'), findsOneWidget);
    await tap(save);
    expect(finance.allTransactions.map((t) => t.amount).toList()..sort(),
        [400, 600]);
    expect(balance('JazzCash'), 4400);
    expect(balance('Alfalah'), 5000);
    // The form is back to a plain, unsplit one.
    expect(amount('JazzCash'), findsNothing);

    // Delete the JazzCash part, then take it back from the popup.
    await tap(tab('History'));
    await tap(find.byWidgetPredicate(
        (w) => w is TransactionTile && w.transaction.amount == 600));
    await tap(find.byTooltip('Delete'));
    await tap(find.text('Delete'));
    expect(finance.allTransactions, hasLength(1));
    expect(balance('JazzCash'), 5000);
    await tap(find.text('Undo'));
    expect(finance.allTransactions, hasLength(2));
    expect(balance('JazzCash'), 4400);

    // An edit with an extra zero, undone from the log.
    await tap(find.byWidgetPredicate(
        (w) => w is TransactionTile && w.transaction.amount == 600));
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount'), '6000');
    await tap(find.text('Save Changes'));
    expect(balance('JazzCash'), -1000);
    await tap(tab('Dashboard'));
    await tap(find.byTooltip('Settings'));
    await tap(find.text('Edit log'));
    await tap(find.widgetWithText(TextButton, 'Undo').first);
    expect(balance('JazzCash'), 4400);
    expect(find.text('Undone'), findsWidgets);

    // Forgot to split: do it while editing. The saved wallet starts with the
    // whole amount.
    await tester.pageBack();
    await settle();
    await tester.pageBack();
    await settle();
    await tap(tab('History'));
    await tap(find.byWidgetPredicate(
        (w) => w is TransactionTile && w.transaction.amount == 600));
    await tap(find.text('Split across wallets'));
    expect(
        tester.widget<TextField>(amount('JazzCash')).controller!.text, '600.0');
    await tester.enterText(amount('JazzCash'), '350');
    await tap(find.byKey(const ValueKey('split-chip-Alfalah')));
    await tester.enterText(amount('Alfalah'), '250');
    await settle();
    await tap(find.text('Save Changes'));
    expect(finance.allTransactions.map((t) => t.amount).toList()..sort(),
        [250, 350, 400]);
    expect(balance('JazzCash'), 4650);
    expect(balance('Alfalah'), 4750);

    // One Undo takes back the whole split.
    await tap(find.text('Undo'));
    expect(finance.allTransactions.map((t) => t.amount).toList()..sort(),
        [400, 600]);
    expect(balance('JazzCash'), 4400);
    expect(balance('Alfalah'), 5000);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
