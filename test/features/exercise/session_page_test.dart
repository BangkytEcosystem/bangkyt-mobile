import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/core/themes/app_theme.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:bangkyt/features/exercise/presentation/pages/_pages.dart';
import 'package:bangkyt/features/exercise/presentation/widgets/_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pose_fixtures.dart';

final _exercise = poseExercises.first;

Future<FakePoseSource> _pump(
  WidgetTester tester, {
  FakePoseSource? source,
  Size? phone,
}) async {
  if (phone != null) {
    tester.view.physicalSize = phone;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  final fake = source ?? FakePoseSource();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: SessionPage(exercise: _exercise, createSource: () => fake),
    ),
  );
  await tester.pumpAndSettle();
  return fake;
}

Future<void> _send(
  WidgetTester tester,
  FakePoseSource source,
  double leftDegrees,
) async {
  source.add(poseFrame(leftDegrees: leftDegrees));
  await _flush(tester);
}

/// The stream event lands in a microtask after the first pump, so the
/// rebuild it triggers needs a second one.
Future<void> _flush(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('the cue is drawn over the preview and never resizes it', (
    tester,
  ) async {
    final source = await _pump(tester);
    final preview = find.byType(PosePreview);

    // Cue showing: nobody in frame yet.
    expect(find.byType(FeedbackBanner), findsOneWidget);
    final sizeWithCue = tester.getSize(preview);

    // Let the resting baseline settle; after that, resting raises no cue.
    for (var i = 0; i < 20; i++) {
      await _send(tester, source, 10);
    }
    expect(find.byType(FeedbackBanner), findsNothing);
    expect(tester.getSize(preview), sizeWithCue);

    // Raising the arm brings a cue back, inside the preview rectangle.
    await _send(tester, source, 90);
    expect(find.byType(FeedbackBanner), findsOneWidget);
    expect(tester.getSize(preview), sizeWithCue);
    final banner = tester.getRect(find.byType(FeedbackBanner));
    final box = tester.getRect(preview);
    expect(banner.top, greaterThanOrEqualTo(box.top));
    expect(banner.bottom, lessThanOrEqualTo(box.bottom));
  });

  testWidgets(
    'side selector stays full width and 56 dp tall on a 360 dp phone',
    (tester) async {
      await _pump(tester, phone: const Size(360, 800));

      final selector = tester.getRect(find.byType(SegmentedButton<BodySide>));
      expect(selector.width, 360 - 32);
      expect(selector.height, AppTheme.minTouchTarget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shows counter, stop button and a framing cue at the start', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('0 / 10'), findsOneWidget);
    expect(find.text('Berhenti'), findsOneWidget);
    expect(find.text('Tubuh belum terlihat'), findsOneWidget);
    expect(
      find.text('Posisikan tubuh bagian atas di dalam bingkai.'),
      findsOneWidget,
    );
  });

  testWidgets('shows the angle and counts reps from frames', (tester) async {
    final source = await _pump(tester);

    await _send(tester, source, 10);
    expect(find.text('Tubuh terlihat'), findsOneWidget);
    expect(find.text('10°'), findsWidgets);

    await _send(tester, source, 90);
    await _send(tester, source, 10);

    expect(find.text('1 / 10'), findsOneWidget);
  });

  testWidgets('asks the patient to sit relaxed while the baseline forms', (
    tester,
  ) async {
    final source = await _pump(tester);

    await _send(tester, source, 10);

    expect(find.text('Duduk tegak dan rileks sebentar.'), findsOneWidget);
  });

  testWidgets('shows a trunk-lean cue once the baseline is ready', (
    tester,
  ) async {
    final source = await _pump(tester);

    for (var i = 0; i < 15; i++) {
      await _send(tester, source, 10);
    }
    source.add(poseFrame(leftDegrees: 10, leanDegrees: 25));
    await _flush(tester);

    expect(find.text('Tegakkan badan.'), findsOneWidget);
  });

  testWidgets('switching side resets the counter', (tester) async {
    final source = await _pump(tester);
    for (final d in [10.0, 90.0, 10.0]) {
      await _send(tester, source, d);
    }
    expect(find.text('1 / 10'), findsOneWidget);

    await tester.tap(find.text('Kanan'));
    await _flush(tester);

    expect(find.text('0 / 10'), findsOneWidget);
  });

  testWidgets('stop button leaves the screen', (tester) async {
    final fake = FakePoseSource();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    SessionPage(exercise: _exercise, createSource: () => fake),
              ),
            ),
            child: const Text('buka'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Berhenti'));
    await tester.pumpAndSettle();
    // The cubit's async close() only finishes once the real event loop turns.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );

    expect(find.byType(SessionPage), findsNothing);
    expect(fake.disposed, isTrue);
  });

  testWidgets('shows the failure message when the camera cannot open', (
    tester,
  ) async {
    await _pump(
      tester,
      source: FakePoseSource(
        failure: const CameraFailure('Izin kamera belum diberikan.'),
      ),
    );

    expect(find.text('Kamera tidak dapat dipakai'), findsOneWidget);
    expect(find.text('Izin kamera belum diberikan.'), findsOneWidget);
    expect(find.text('Kembali'), findsWidgets);
  });
}
