import 'package:bangkyt/core/themes/app_theme.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/home/presentation/pages/_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('lists every exercise as a card', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const HomePage()),
    );

    expect(find.text('Latihan hari ini'), findsOneWidget);
    for (final exercise in poseExercises) {
      expect(find.text(exercise.nameId), findsOneWidget);
    }
  });
}
