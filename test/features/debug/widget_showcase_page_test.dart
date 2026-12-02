import 'package:bangkyt/app.dart';
import 'package:bangkyt/features/debug/presentation/pages/_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home opens the showcase and back returns', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    // With the hand exercises listed, the button is below the fold, and the
    // list builds its children lazily.
    await tester.scrollUntilVisible(find.text('Galeri widget (debug)'), 200);
    await tester.tap(find.text('Galeri widget (debug)'));
    await tester.pumpAndSettle();
    expect(find.byType(WidgetShowcasePage), findsOneWidget);
    expect(find.text('Galeri Widget'), findsOneWidget);

    await tester.tap(find.byTooltip('Kembali'));
    await tester.pumpAndSettle();
    expect(find.byType(WidgetShowcasePage), findsNothing);
  });

  testWidgets('every section lays out without overflow', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WidgetShowcasePage()));

    for (final section in [
      'Tombol',
      'Kolom teks',
      'Chip status',
      'Banner umpan balik',
      'Kartu latihan',
      'Keadaan kosong',
      'Memuat',
      'Navigasi bawah',
    ]) {
      await tester.scrollUntilVisible(
        find.text(section),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'section "$section"');
    }

    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pump();
    expect(tester.takeException(), isNull);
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
