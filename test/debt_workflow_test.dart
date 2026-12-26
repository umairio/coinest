// Runs the actual forms and CSV export/import against an isolated SQLite DB.
import 'dart:io';

import 'package:expense_tracker/main.dart';
import 'package:expense_tracker/pages/add_transaction_page.dart';
import 'package:expense_tracker/pages/widgets/app_bottom_navigation.dart';
import 'package:expense_tracker/pages/widgets/recent_transactions_list.dart';
import 'package:expense_tracker/pages/widgets/transaction_tile.dart';
import 'package:expense_tracker/providers/finance_provider.dart';
import 'package:expense_tracker/providers/wallet_provider.dart';
import 'package:expense_tracker/services/database_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Downloads extends PathProviderPlatform {
  _Downloads(this.path);
  final String path;
  @override
  Future<String?> getDownloadsPath() async => path;
}

Finder field(String label) => find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == label,
    );

Future<void> flushIo(WidgetTester tester) async {
  await tester
      .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
  await tester.pumpAndSettle();
}

Future<void> tab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(
      of: find.byType(AppBottomNavigation), matching: find.text(label)));
  await tester.pumpAndSettle();
}

Future<void> createDebt(WidgetTester tester, String direction,
    {String? wallet, bool cash = true, String note = 'Workflow debt'}) async {
  await tab(tester, 'Ledger');
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ChoiceChip, direction));
  await tester.enterText(field('Contact'), 'Workflow Contact');
  await tester.enterText(field('Amount'), '1234');
  await tester.enterText(field('Note (optional)'), note);
  if (!cash) {
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
  }
  if (wallet != null) {
    await tester.ensureVisible(find.text(wallet));
    await tester.tap(find.text(wallet));
  }
  await tester.ensureVisible(find.text('Save'));
  await tester.tap(find.text('Save'));
  await flushIo(tester);
}

Future<void> openLedgerDebt(WidgetTester tester) async {
  await tab(tester, 'Ledger');
  await tester.tap(find.text('Workflow Contact'));
  await tester.pumpAndSettle();
  await tester.tap(find.byType(TransactionTile));
  await flushIo(tester);
}

Future<void> changeDate(WidgetTester tester, DateTime date) async {
  await tester.tap(find.byIcon(Icons.calendar_today));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.edit_outlined));
  await tester.pumpAndSettle();
  await tester.enterText(
      find.descendant(
          of: find.byType(DatePickerDialog), matching: find.byType(TextField)),
      '${date.month}/${date.day}/${date.year}');
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Save Changes'));
  await flushIo(tester);
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  late FinanceProvider finance;
  late WalletProvider wallets;
  Uint8List? pickedBytes;
  final originalPaths = PathProviderPlatform.instance;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    temp = await Directory.systemTemp.createTemp('debt_workflow_');
    await databaseFactory.setDatabasesPath(temp.path);
    PathProviderPlatform.instance = _Downloads(temp.path);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('miguelruivo.flutter.plugins.filepicker'),
      (call) async => [
        {
          'name': 'backup.csv',
          'path': '${temp.path}/backup.csv',
          'size': pickedBytes!.length,
          'bytes': pickedBytes,
        }
      ],
    );
  });

  tearDownAll(() async {
    PathProviderPlatform.instance = originalPaths;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('miguelruivo.flutter.plugins.filepicker'), null);
    await (await DatabaseHelper.instance.database).close();
    await temp.delete(recursive: true);
  });

  Future<void> launch(WidgetTester tester) async {
    tester.view.physicalSize = const Size(600, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      await DatabaseHelper.instance.deleteAllTransactions();
      SharedPreferences.setMockInitialValues(
          {'migrated_prefs_expenses_v1': true});
      finance = FinanceProvider(await SharedPreferences.getInstance());
      wallets = WalletProvider();
      while (finance.isLoading || wallets.isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider.value(value: finance),
      ChangeNotifierProvider.value(value: wallets),
    ], child: const MyApp()));
    await flushIo(tester);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      finance.dispose();
      wallets.dispose();
    });
  }

  for (final direction in ['Gave', 'Got Back', 'Borrowed', 'Paid Back']) {
    testWidgets('$direction created in Ledger stays synced after date edit',
        (tester) async {
      await launch(tester);
      await createDebt(tester, direction);
      final original = finance.ledgerTransactions.single;
      await tab(tester, 'Dashboard');
      expect(
          tester
              .widget<RecentTransactionsList>(
                  find.byType(RecentTransactionsList))
              .transactions
              .single
              .id,
          original.id);
      await openLedgerDebt(tester);
      final previousMonthEnd =
          DateTime(DateTime.now().year, DateTime.now().month, 0);
      await changeDate(tester, previousMonthEnd);
      expect(finance.ledgerTransactions.single.id, original.id);
      expect(finance.ledgerTransactions.single.date, previousMonthEnd);
      expect(finance.ledgerTransactions.single.contact, 'Workflow Contact');
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tab(tester, 'Dashboard');
      expect(
          tester
              .widget<RecentTransactionsList>(
                  find.byType(RecentTransactionsList))
              .transactions,
          isEmpty);
    });
  }

  for (final replace in [false, true]) {
    for (final cash in [false, true]) {
      testWidgets(
        'CSV ${replace ? 'replace' : 'append'} preserves debt identity, contact and cash=$cash',
        (tester) async {
          await launch(tester);
          const note = 'Debt, lunch\nLunch "split" – دوست';
          await createDebt(tester, 'Gave', cash: cash, note: note);
          if (cash) {
            await openLedgerDebt(tester);
            await tester.ensureVisible(find.text('Alfalah'));
            await tester.tap(find.text('Alfalah'));
            await tester.tap(find.text('Save Changes'));
            await flushIo(tester);
            await tester.pageBack();
            await tester.pumpAndSettle();
          }
          final original = finance.ledgerTransactions.single;
          if (cash) expect(original.walletId, isNotNull);
          await tester.tap(find.byTooltip('Settings'));
          await flushIo(tester);
          await tester.tap(find.text('Export Data to CSV'));
          await flushIo(tester);
          await tester.pump(const Duration(seconds: 5));
          await tester.pumpAndSettle();
          final path =
              '${temp.path}/finance_export_${DateTime.now().toIso8601String().split('T')[0]}.csv';
          pickedBytes = await tester.runAsync(() => File(path).readAsBytes());
          expect(pickedBytes, isNotNull);
          await tester.tap(find.text('Import Data from CSV'));
          await flushIo(tester);
          await tester.tap(find.text(replace ? 'Replace All' : 'Append'));
          await flushIo(tester);
          // Export/import notifications can queue; let both dismiss before
          // tapping Save, just as a user would wait for the overlay to clear.
          for (var i = 0; i < 2; i++) {
            await tester.pump(const Duration(seconds: 5));
            await tester.pumpAndSettle();
          }
          final stored = await tester
              .runAsync(() => DatabaseHelper.instance.getAllTransactions());
          expect(stored, hasLength(1));
          final restored = finance.ledgerTransactions.single;
          expect(restored.toMap(), original.toMap());
          expect(finance.allTransactions, cash ? hasLength(1) : isEmpty);
          await tester.pageBack();
          await tester.pumpAndSettle();
          if (cash) {
            await tab(tester, 'Dashboard');
            await tester.ensureVisible(find.text(original.description));
            await tester.tap(find.text(original.description));
            await flushIo(tester);
            final editor = tester
                .widget<AddTransactionPage>(find.byType(AddTransactionPage));
            expect(editor.existingTransaction!.id, original.id);
            expect(find.widgetWithText(TextFormField, 'Workflow Contact'),
                findsOneWidget);
            await tester.pageBack();
            await tester.pumpAndSettle();
          }
          await openLedgerDebt(tester);
          final previousMonthEnd =
              DateTime(DateTime.now().year, DateTime.now().month, 0);
          await changeDate(tester, previousMonthEnd);
          expect(finance.ledgerTransactions.single.date, previousMonthEnd);
          expect(finance.ledgerTransactions.single.id, original.id);
          await tester.pageBack();
          await tester.pumpAndSettle();
          await tab(tester, 'Dashboard');
          expect(
              tester
                  .widget<RecentTransactionsList>(
                      find.byType(RecentTransactionsList))
                  .transactions,
              isEmpty);
        },
      );
    }
  }

  testWidgets('legacy five-column LF CSV remains importable', (tester) async {
    await launch(tester);
    final today = DateTime.now().toIso8601String();
    pickedBytes = Uint8List.fromList(('Type,Date,Amount,Description,Category\n'
            'Expense,$today,1234,Old debt,Debt Given\n')
        .codeUnits);
    await tester.tap(find.byTooltip('Settings'));
    await flushIo(tester);
    await tester.tap(find.text('Import Data from CSV'));
    await flushIo(tester);
    await tester.tap(find.text('Append'));
    await flushIo(tester);
    expect(finance.allTransactions.single.category, 'Debt Given');
    expect(finance.allTransactions.single.contact, isNull);
    expect(finance.allTransactions.single.countsAsCash, isTrue);
  });
}
