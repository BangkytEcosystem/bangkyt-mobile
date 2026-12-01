import 'package:bangkyt/app.dart';
import 'package:bangkyt/features/debug/presentation/pages/_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home opens the showcase and back returns', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Galeri widget (debug)'));
    await tester.pumpAndSettle();
    expect(find.byType(WidgetShowcasePage), findsOneWidget);
    expect(find.text('Galeri Widget'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.byType(WidgetShowcasePage), findsNothing);
  });

  testWidgets('loading toggle swaps button labels for spinners', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: WidgetShowcasePage()));

    expect(find.text('primary / filled'), findsOneWidget);
    await tester.tap(find.widgetWithText(SwitchListTile, 'Memuat'));
    await tester.pump();
    expect(find.text('primary / filled'), findsNothing);
  });
}
