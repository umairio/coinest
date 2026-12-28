// Preview only: the real app, filled with made-up data, or with a CSV export
// served to it: --dart-define=DATA_URL=http://127.0.0.1:8766/data.csv
// Run with: flutter run -d chrome -t tool/demo.dart
import 'dart:async';

import 'package:coinest/main.dart' as app;
import 'package:coinest/models/transaction_record.dart';
import 'package:coinest/models/transaction_type.dart';
import 'package:coinest/providers/finance_provider.dart';
import 'package:coinest/providers/wallet_provider.dart';
import 'package:coinest/utils/categories.dart';
import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
// ignore: depend_on_referenced_packages
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

void main() {
  // It clears all data first, so never run it where real data lives.
  if (!kIsWeb) throw UnsupportedError('The demo runs on web only.');
  app.main();
  Timer.periodic(const Duration(milliseconds: 300), (timer) async {
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return;
    BuildContext? context;
    void find(Element e) {
      if (e.widget is app.MyApp) context = e;
      if (context == null) e.visitChildren(find);
    }

    root.visitChildren(find);
    if (context == null) return;
    final finance = context!.read<FinanceProvider>();
    final wallets = context!.read<WalletProvider>();
    if (finance.isLoading || wallets.isLoading) return;
    timer.cancel();
    const url = String.fromEnvironment('DATA_URL');
    if (url.isEmpty) {
      await seed(finance, wallets);
    } else {
      await load(finance, wallets, await http.read(Uri.parse(url)));
    }
  });
}

/// Fills the app from an exported CSV.
Future<void> load(
    FinanceProvider finance, WalletProvider wallets, String csv) async {
  final rows = const CsvToListConverter(shouldParseNumbers: false, eol: '\n')
      .convert(csv.replaceAll('\r\n', '\n'));
  final header = [for (final cell in rows.first) '$cell'];
  await finance.clearAllData();
  await finance.bulkImportTransactions([
    for (final row in rows.skip(1))
      if (row.length == header.length)
        () {
          String at(String name) => '${row[header.indexOf(name)]}';
          return TransactionRecord(
            id: at('ID'),
            type: at('Type') == 'Income'
                ? TransactionType.income
                : TransactionType.expense,
            category: at('Category'),
            amount: double.parse(at('Amount')),
            date: DateTime.parse(at('Date')),
            description: at('Description'),
            contact: at('Contact').isEmpty ? null : at('Contact'),
            countsAsCash: at('CountsAsCash') != '0',
          );
        }(),
  ]);
  for (final (i, wallet) in wallets.wallets.indexed) {
    await wallets.updateBalance(wallet.id, 3500.0 * (i + 1));
  }
}

Future<void> seed(FinanceProvider finance, WalletProvider wallets) async {
  await finance.clearAllData();
  final now = DateTime.now();
  DateTime day(int monthsAgo, int daysAgo) =>
      DateTime(now.year, now.month - monthsAgo, now.day - daysAgo);

  Future<void> add(TransactionType type, String category, num amount,
          DateTime date, String description,
          {String? contact, bool cash = true}) =>
      finance.addTransaction(
          type: type,
          category: category,
          amount: amount.toDouble(),
          date: date,
          description: description,
          contact: contact,
          countsAsCash: cash);

  const salary = [82000, 91000, 88000, 99000, 94000, 115000];
  const rent = [18000, 26000, 37000, 22000, 31000, 20000];
  for (var i = 0; i < 6; i++) {
    final ago = 5 - i;
    await add(TransactionType.income, 'Salary', salary[i], day(ago, 9), 'Pay');
    await add(TransactionType.expense, 'Home', rent[i], day(ago, 8), 'Rent');
    await add(TransactionType.expense, 'Food', 4200 + i * 350, day(ago, 2),
        'Grocery');
  }

  // Small daily spending, so the calendar has something to show.
  for (var d = 1; d < 300; d++) {
    if (d % 7 == 3 || d % 11 == 5) continue;
    await add(TransactionType.expense, 'Food', 150 + (d * 137) % 1900,
        day(0, d), 'Daily');
  }

  var n = 0;
  for (final category in Categories.expense) {
    await add(TransactionType.expense, category, 450 + 230 * n, day(0, n % 7),
        '$category sample');
    n++;
  }
  for (final category in Categories.income) {
    await add(TransactionType.income, category, 1500 + 400 * n, day(0, n % 5),
        '$category sample');
    n++;
  }

  // Ledger: people who owe you, people you owe, and a settled one.
  await add(TransactionType.expense, 'Debt Given', 12000, day(1, 3), 'Loan',
      contact: 'Ali');
  await add(TransactionType.income, 'Debt back', 4000, day(0, 4), 'Part paid',
      contact: 'Ali');
  await add(TransactionType.income, 'Debt taken', 8000, day(0, 6), 'Borrowed',
      contact: 'Sara');
  await add(TransactionType.expense, 'Debt Given', 2500, day(2, 1), 'Lunch',
      contact: 'Hamza', cash: false);
  await add(TransactionType.income, 'Debt back', 2500, day(1, 1), 'Paid',
      contact: 'Hamza', cash: false);

  for (final (category, planned) in [
    ('Home', 25000),
    ('Food', 8000),
    ('Fuel', 3000),
    ('Leisure', 2000),
  ]) {
    await finance.setPlannedAmount(
        TransactionType.expense, category, planned.toDouble());
  }
  await finance.setPlannedAmount(TransactionType.income, 'Salary', 90000);

  TransactionRecord sample(String description) =>
      finance.allTransactions.firstWhere((t) => t.description == description);
  final slip = sample('Food sample');
  await finance.updateTransaction(slip.copyWith(amount: slip.amount * 10));
  await finance.deleteTransaction(sample('Fuel sample').id);

  for (final (i, wallet) in wallets.wallets.indexed) {
    await wallets.updateBalance(wallet.id, 3500.0 * (i + 1));
  }
}
