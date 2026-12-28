import 'dart:io';

import 'package:coinest/pages/wallets_page.dart';
import 'package:coinest/providers/finance_provider.dart';
import 'package:coinest/providers/wallet_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('dragging a wallet changes its place for good', (tester) async {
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
      final dir = await Directory.systemTemp.createTemp('order');
      await databaseFactory.setDatabasesPath(dir.path);
      finance = FinanceProvider(await SharedPreferences.getInstance());
      wallets = WalletProvider();
      while (finance.isLoading || wallets.isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpWidget(MultiProvider(providers: [
      ChangeNotifierProvider.value(value: finance),
      ChangeNotifierProvider.value(value: wallets),
    ], child: const MaterialApp(home: WalletsPage())));
    await settle();
    final before = [for (final w in wallets.wallets) w.name];

    expect(before, ['Alfalah', 'JazzCash', 'Nayapay', 'EasyPaisa', 'Savings']);

    final drag = await tester
        .startGesture(tester.getCenter(find.byIcon(Icons.drag_handle).first));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(0, 20));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await drag.up();
    await settle();

    final after = [for (final w in wallets.wallets) w.name];
    expect(after, isNot(before));
    expect(after.toSet(), before.toSet());
    expect(after.indexOf(before.first), greaterThan(0));

    // Still so after the app is opened again.
    late WalletProvider reopened;
    await tester.runAsync(() async {
      reopened = WalletProvider();
      while (reopened.isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    expect([for (final w in reopened.wallets) w.name], after);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
