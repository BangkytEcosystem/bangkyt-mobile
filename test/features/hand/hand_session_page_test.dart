import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/core/themes/app_theme.dart';
import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/hand/domain/hand_exercise.dart';
import 'package:bangkyt/features/hand/presentation/pages/_pages.dart';
import 'package:bangkyt/features/hand/presentation/widgets/_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bangkyt/features/hand/domain/hand_landmarks.dart';

import '../../helpers/hand_fixtures.dart';
import '../../helpers/hand_session_fixtures.dart';

HandExercise _exercise(String id) =>
    handExercises.firstWhere((e) => e.id == id);

/// A phone-sized surface so layout bugs show up (the default is 800x600).
void _phoneSize(WidgetTester tester, {double width = 400}) {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<FakeHandSource> _pump(
  WidgetTester tester, {
  FakeHandSource? source,
  String id = 'hand_open_close',
  double width = 400,
}) async {
  _phoneSize(tester, width: width);
  final fake = source ?? FakeHandSource();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: HandSessionPage(exercise: _exercise(id), createSource: () => fake),
    ),
  );
  await tester.pumpAndSettle();
  return fake;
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
    const noHandCue = 'Dekatkan tangan ke kamera, sekitar 30-50 cm.';
    final preview = find.byType(HandPreview);

    // Cue showing: no hand yet.
    expect(find.text(noHandCue), findsOneWidget);
    final sizeWithCue = tester.getSize(preview);

    // Hand visible and resting: no cue at all.
    source.add(handFrame(openHand()));
    await _flush(tester);
    expect(find.text(noHandCue), findsNothing);
    expect(tester.getSize(preview), sizeWithCue);

    // A different cue appears; it sits inside the preview's rectangle.
    source.add(handFrame(fist()));
    await _flush(tester);
    expect(tester.getSize(preview), sizeWithCue);
    final banner = tester.getRect(find.byType(FeedbackBanner));
    final box = tester.getRect(preview);
    expect(banner.top, greaterThanOrEqualTo(box.top));
    expect(banner.bottom, lessThanOrEqualTo(box.bottom));
    expect(banner.left, greaterThanOrEqualTo(box.left));
    expect(banner.right, lessThanOrEqualTo(box.right));
  });

  testWidgets(
    'side selector stays full width and 56 dp tall on a 360 dp phone',
    (tester) async {
      await _pump(tester, width: 360);

      final selector = tester.getRect(find.byType(SegmentedButton<BodySide>));
      expect(selector.width, 360 - 32);
      expect(selector.height, AppTheme.minTouchTarget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Kanan'));
      await tester.pump();
      final chip = tester.getRect(find.byType(StatusChip));
      expect(chip.right, lessThanOrEqualTo(360 - 16));
    },
  );

  testWidgets('shows counter, stop button and a framing cue at the start', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('0 / 10'), findsOneWidget);
    expect(find.text('Berhenti'), findsOneWidget);
    expect(find.text('Tangan belum terlihat'), findsOneWidget);
    expect(
      find.text('Dekatkan tangan ke kamera, sekitar 30-50 cm.'),
      findsOneWidget,
    );
  });

  testWidgets('shows the metric and counts reps from frames', (tester) async {
    final source = await _pump(tester);

    source.add(handFrame(openHand()));
    await _flush(tester);
    expect(find.text('Tangan terlihat'), findsOneWidget);
    expect(find.text('Tekukan jari'), findsOneWidget);
    expect(find.text('0°'), findsOneWidget);

    source.add(handFrame(fist()));
    await _flush(tester);
    expect(find.text('90°'), findsOneWidget);
    expect(find.text('Bagus! Pertahankan.'), findsOneWidget);

    source.add(handFrame(openHand()));
    await _flush(tester);
    expect(find.text('1 / 10'), findsOneWidget);
  });

  testWidgets('tells the user when only the other hand is visible', (
    tester,
  ) async {
    final source = await _pump(tester);

    source.add(handFrame(fist(), side: BodySide.right));
    await _flush(tester);

    expect(find.text('Tangan belum terlihat'), findsOneWidget);
    expect(
      find.text('Yang terlihat tangan kanan. Ganti pilihan Kiri atau Kanan.'),
      findsOneWidget,
    );
  });

  testWidgets('switching to Kanan follows the right hand', (tester) async {
    final source = await _pump(tester);

    await tester.tap(find.text('Kanan'));
    await _flush(tester);
    source.add(handFrame(fist(), side: BodySide.right));
    await _flush(tester);

    expect(find.text('Tangan terlihat'), findsOneWidget);
    expect(find.text('90°'), findsOneWidget);
  });

  testWidgets('thumb opposition shows its own label and unit', (tester) async {
    final source = await _pump(tester, id: 'thumb_opposition');

    source.add(
      handFrame(buildHand(thumbTip: openHand()[Finger.indexFinger.tip])),
    );
    await _flush(tester);

    expect(find.text('Kedekatan ibu jari'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('Target 75-100%'), findsOneWidget);
  });

  testWidgets('keeps pipeline diagnostics off the patient screen', (
    tester,
  ) async {
    final source = await _pump(tester);
    source
      ..droppedFrames = 3
      ..conversionMs = 4.2;

    source.add(handFrame(openHand()));
    await _flush(tester);

    // They live in Test Mode (Tangan) now.
    expect(find.textContaining('Terdeteksi'), findsNothing);
    expect(find.textContaining('lewat'), findsNothing);
    expect(find.textContaining('konversi'), findsNothing);
  });

  testWidgets('shows the failure when the model or camera cannot start', (
    tester,
  ) async {
    await _pump(
      tester,
      source: FakeHandSource(
        failure: const DetectionFailure('Pengenal tangan tidak dapat dimulai.'),
      ),
    );

    expect(find.text('Pengenal tangan tidak dapat dipakai'), findsOneWidget);
    expect(find.text('Pengenal tangan tidak dapat dimulai.'), findsOneWidget);
  });

  testWidgets('disposes the source when the page goes away', (tester) async {
    final source = await _pump(tester);

    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));

    expect(source.disposed, isTrue);
  });
}
