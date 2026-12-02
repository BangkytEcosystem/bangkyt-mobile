import 'package:bangkyt/app.dart';
import 'package:bangkyt/core/themes/app_theme.dart';
import 'package:bangkyt/features/exercise/presentation/pages/_pages.dart'
    as exercise;
import 'package:bangkyt/features/hand/presentation/pages/_pages.dart' as hand;
import 'package:bangkyt/services/router_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/hand_session_fixtures.dart';
import 'helpers/pose_fixtures.dart';

Future<void> _pumpRoute(WidgetTester tester, String? id) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: buildSessionRoute(
        id,
        createPoseSource: FakePoseSource.new,
        createHandSource: FakeHandSource.new,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a pose exercise id opens the pose session', (tester) async {
    await _pumpRoute(tester, 'shoulder_flexion');

    expect(find.byType(exercise.SessionPage), findsOneWidget);
    expect(find.byType(hand.HandSessionPage), findsNothing);
    expect(find.text('Angkat Lengan ke Depan'), findsOneWidget);
  });

  testWidgets('a hand exercise id opens the hand session', (tester) async {
    await _pumpRoute(tester, 'hand_open_close');

    expect(find.byType(hand.HandSessionPage), findsOneWidget);
    expect(find.byType(exercise.SessionPage), findsNothing);
    expect(find.text('Buka Tutup Tangan'), findsOneWidget);
  });

  testWidgets('an unknown id shows a not-found message', (tester) async {
    await _pumpRoute(tester, 'does_not_exist');

    expect(find.text('Latihan tidak ditemukan'), findsOneWidget);
  });

  testWidgets('Hari ini lists the hand exercises after the pose ones', (
    tester,
  ) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.text('Angkat Lengan ke Depan'), findsOneWidget);
    expect(find.text('Buka Tutup Tangan'), findsOneWidget);
    expect(find.text('Sentuh Jari dengan Ibu Jari'), findsOneWidget);
  });
}
