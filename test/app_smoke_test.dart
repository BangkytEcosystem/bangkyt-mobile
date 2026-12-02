import 'package:bangkyt/app.dart';
import 'package:bangkyt/features/home/presentation/pages/_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App shows the home page', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('the unbranded build never shows the app name', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.textContaining('bangkyt', findRichText: true), findsNothing);
    // The title also shows in the task switcher.
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect((app.title ?? '').toLowerCase(), isNot(contains('bangkyt')));
  });
}
