import 'package:bangkyt/app.dart';
import 'package:bangkyt/features/test_mode/presentation/pages/_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('long-pressing the Hari ini title opens Test Mode', (
    tester,
  ) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    // "Hari ini" is also a tab label, so look in the app bar only.
    final title = find.descendant(
      of: find.byType(AppBar),
      matching: find.text('Hari ini'),
    );

    // A plain tap must not reveal it.
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(find.byType(TestModePage), findsNothing);

    await tester.longPress(title);
    await tester.pump();

    expect(find.byType(TestModePage), findsOneWidget);
    expect(find.text('Mode Uji'), findsOneWidget);
  });
}
