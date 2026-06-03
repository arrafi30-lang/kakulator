import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kakulator/main.dart';

void main() {
  testWidgets('calculator accepts expression input', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KakulatorApp());

    expect(find.text('Kakulator'), findsOneWidget);

    await tester.tap(find.text('7'));
    await tester.pump();
    await tester.tap(find.text('+'));
    await tester.pump();
    await tester.tap(find.text('5'));
    await tester.pump();

    final expression = tester.widget<Text>(
      find.byKey(const Key('calculator-expression')),
    );

    expect(find.byIcon(Icons.calculate_outlined), findsOneWidget);
    expect(expression.data, '7+5');
  });
}
