import 'package:coinest/pages/widgets/month_bar_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('tapping a month picks it', (tester) async {
    DateTime? picked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MonthBarChart(
          history: const [],
          today: DateTime(2026, 3, 12),
          selected: DateTime(2026, 3, 12),
          onSelected: (month) => picked = month,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey(DateTime(2026, 1))));
    expect(picked, DateTime(2026, 1));
  });
}
