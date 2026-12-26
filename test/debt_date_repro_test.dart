// Diagnostic reproduction; sqflite_common_ffi is supplied by the existing
// sqflite_common_ffi_web dependency. Uses a temporary database only.
import 'dart:io';

import 'package:expense_tracker/main.dart';
import 'package:expense_tracker/models/transaction_record.dart';
import 'package:expense_tracker/models/transaction_type.dart';
import 'package:expense_tracker/pages/add_transaction_page.dart';
import 'package:expense_tracker/pages/widgets/app_bottom_navigation.dart';
import 'package:expense_tracker/pages/widgets/recent_transactions_list.dart';
import 'package:expense_tracker/pages/widgets/transaction_tile.dart';
import 'package:expense_tracker/providers/finance_provider.dart';
import 'package:expense_tracker/providers/wallet_provider.dart';
import 'package:expense_tracker/services/database_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<String> readDetails(WidgetTester tester) async {
  await tester.runAsync(() async {
    await tester.tap(find.byTooltip('Transaction details'));
    // Let the direct SQLite read finish before pumping the dialog.
    await Future<void>.delayed(const Duration(milliseconds: 30));
  });
  await tester.pumpAndSettle();
  final details = tester
      .widget<SelectableText>(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(SelectableText),
        ),
      )
      .data!;
  await tester.tap(find.text('Close'));
  await tester.pumpAndSettle();
  return details;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    temp = await Directory.systemTemp.createTemp('debt_date_repro_');
    await databaseFactory.setDatabasesPath(temp.path);
  });

  tearDownAll(() async {
    await (await DatabaseHelper.instance.database).close();
    await temp.delete(recursive: true);
  });

  for (final duplicate in [false, true]) {
    testWidgets(
      duplicate
          ? 'legacy duplicate reproduces stale dashboard date and blank contact'
          : 'single debt edited from ledger leaves dashboard after month change',
      (tester) async {
        tester.view.physicalSize = const Size(600, 1400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final now = DateTime.now();
        // 30 September is the reported case. Keep the test useful in other
        // months by using the last day of the preceding month then.
        final oldDate = DateTime(now.year, now.month, 0);
        final currentDate = DateTime(now.year, now.month, 1);
        late FinanceProvider finance;
        late WalletProvider wallets;
        await tester.runAsync(() async {
          await DatabaseHelper.instance.deleteAllTransactions();
          final entry = TransactionRecord(
            id: 'ledger-entry',
            type: TransactionType.expense,
            category: 'Debt Given',
            amount: 1234,
            date: currentDate,
            description: 'Debt date reproduction',
            contact: 'Repro Contact',
          );
          await DatabaseHelper.instance.insertTransaction(entry);
          if (duplicate) {
            await DatabaseHelper.instance.insertTransaction(TransactionRecord(
              id: 'older-contactless-entry',
              type: entry.type,
              category: entry.category,
              amount: entry.amount,
              date: entry.date,
              description: entry.description,
            ));
          }
          SharedPreferences.setMockInitialValues({
            'migrated_prefs_expenses_v1': true,
          });
          finance = FinanceProvider(await SharedPreferences.getInstance());
          wallets = WalletProvider();
          while (finance.isLoading || wallets.isLoading) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        await tester.pumpWidget(MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: finance),
            ChangeNotifierProvider.value(value: wallets),
          ],
          child: const MyApp(),
        ));
        await tester.pumpAndSettle();
        expect(
            tester
                .widget<RecentTransactionsList>(
                    find.byType(RecentTransactionsList))
                .transactions
                .length,
            duplicate ? 2 : 1);

        final nav = find.byType(AppBottomNavigation);
        await tester
            .tap(find.descendant(of: nav, matching: find.text('Ledger')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Repro Contact'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(TransactionTile));
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 30));
        });
        await tester.pumpAndSettle();

        expect(find.widgetWithText(TextFormField, 'Repro Contact'),
            findsOneWidget);
        final ledgerDetails = await readDetails(tester);
        expect(ledgerDetails, contains('Transaction ID: ledger-entry'));
        expect(ledgerDetails, contains('Saved contact: Repro Contact'));
        await tester.tap(find.byIcon(Icons.calendar_today));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.edit_outlined));
        await tester.pumpAndSettle();
        await tester.enterText(
            find.descendant(
                of: find.byType(DatePickerDialog),
                matching: find.byType(TextField)),
            '${oldDate.month}/${oldDate.day}/${oldDate.year}');
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save Changes'));
        await tester.runAsync(() async {
          for (var i = 0; i < 100; i++) {
            if (finance.transactionsForContact('Repro Contact').single.date ==
                oldDate) {
              return;
            }
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
          fail('Save did not update the ledger transaction');
        });
        await tester.pumpAndSettle();
        expect(find.byType(AddTransactionPage), findsNothing);
        final saved = finance.transactionsForContact('Repro Contact').single;
        expect(saved.id, 'ledger-entry');
        expect(saved.date, oldDate);
        expect(
            tester
                .widget<TransactionTile>(find.byType(TransactionTile))
                .transaction
                .date,
            oldDate);

        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester
            .tap(find.descendant(of: nav, matching: find.text('Dashboard')));
        await tester.pumpAndSettle();
        final dashboard = tester.widget<RecentTransactionsList>(
            find.byType(RecentTransactionsList));
        expect(dashboard.transactions.map((t) => t.id),
            duplicate ? ['older-contactless-entry'] : isEmpty);
        if (duplicate) {
          expect(dashboard.transactions.single.date, currentDate);
          await tester.ensureVisible(find.text('Debt date reproduction'));
          await tester.tap(find.text('Debt date reproduction'));
          await tester.pumpAndSettle();
          final editor = tester
              .widget<AddTransactionPage>(find.byType(AddTransactionPage));
          expect(editor.existingTransaction!.contact, isNull);
          final dashboardDetails = await readDetails(tester);
          expect(dashboardDetails,
              contains('Transaction ID: older-contactless-entry'));
          expect(dashboardDetails, contains('Saved contact: Not set'));
          await tester.tap(find.text('Save Changes'));
          await tester.pumpAndSettle();
          expect(find.text('Please enter a contact name'), findsOneWidget);

          // Also verify that Details can detect a stale view by changing
          // storage independently of the entry passed to the edit screen.
          await tester.runAsync(() async {
            await DatabaseHelper.instance.updateTransaction(
              editor.existingTransaction!.copyWith(date: oldDate),
            );
          });
          final staleDetails = await readDetails(tester);
          expect(
              staleDetails,
              contains(
                  'The saved date differs from the date shown when this entry was opened.'));
          final stored = await tester.runAsync(() => DatabaseHelper.instance
              .getTransactionById('older-contactless-entry'));
          expect(stored!.date, oldDate);
          final missing = await tester.runAsync(
              () => DatabaseHelper.instance.getTransactionById('missing-id'));
          expect(missing, isNull);
        }
        // ignore: avoid_print
        print(
            'CASE duplicate=$duplicate: saved ledger date=${saved.formattedDate}; '
            'dashboard IDs=${dashboard.transactions.map((t) => t.id).toList()}');
        await tester.pumpWidget(const SizedBox.shrink());
        finance.dispose();
        wallets.dispose();
      },
    );
  }
}
