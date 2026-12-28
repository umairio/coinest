import 'package:coinest/models/transaction_record.dart';
import 'package:coinest/models/transaction_type.dart';
import 'package:coinest/pages/widgets/spending_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a tapped day shows what was spent, without income',
      (tester) async {
    final day = DateTime(2026, 3, 10);
    TransactionRecord tx(String id, TransactionType type, double amount) =>
        TransactionRecord(
            id: id,
            type: type,
            category: 'Food',
            amount: amount,
            date: day.add(const Duration(hours: 13)),
            description: '');

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SpendingCalendar(
          today: DateTime(2026, 3, 12),
          transactions: [
            tx('a', TransactionType.expense, 300),
            tx('b', TransactionType.expense, 200),
            tx('c', TransactionType.income, 9000),
          ],
        ),
      ),
    ));

    await tester.tap(find.byKey(ValueKey(day)));
    await tester.pump();

    expect(find.textContaining('Rs. 500 spent'), findsOneWidget);
    // Days after today have no square.
    expect(find.byKey(ValueKey(DateTime(2026, 3, 13))), findsNothing);
  });
}
