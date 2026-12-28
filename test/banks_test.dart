import 'dart:io';

import 'package:coinest/pages/widgets/bank_name_field.dart';
import 'package:coinest/utils/banks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every bank has its logo, and names are matched loosely', () {
    for (final bank in banks) {
      expect(File(bank.asset).existsSync(), isTrue, reason: bank.name);
    }
    // The wallets the app starts with.
    for (final (name, slug) in [
      ('Alfalah', 'alfalah'),
      ('JazzCash', 'jazzcash'),
      ('EasyPaisa', 'easypaisa'),
      ('Nayapay', 'nayapay'),
    ]) {
      expect(bankFor(name, 'smartphone')?.slug, slug);
    }
    expect(bankFor('Savings', 'savings'), isNull);
    // A picked bank stays after the wallet is renamed.
    expect(bankFor('Salary account', 'bank:meezan')?.slug, 'meezan');
    expect(suggestBanks('mee').first.name, 'Meezan Bank');
    expect(suggestBanks(''), isEmpty);
  });

  testWidgets('typing suggests a bank and picking it fills the name',
      (tester) async {
    final name = TextEditingController();
    Bank? picked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: BankNameField(
            controller: name,
            onPicked: (bank) => picked = bank,
            onTyped: () {}),
      ),
    ));
    await tester.enterText(find.byType(TextFormField), 'meez');
    await tester.pump();
    await tester.tap(find.text('Meezan Bank'));
    await tester.pump();

    expect(name.text, 'Meezan Bank');
    expect(picked?.iconKey, 'bank:meezan');
    expect(find.byType(ListTile), findsNothing);
  });
}
