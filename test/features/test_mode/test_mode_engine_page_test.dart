import 'dart:async';

import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/core/themes/app_theme.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/hand/domain/hand_landmarks.dart';
import 'package:bangkyt/features/test_mode/domain/test_csv.dart';
import 'package:bangkyt/features/test_mode/presentation/pages/_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_csv_exporter.dart';
import '../../helpers/hand_fixtures.dart';
import '../../helpers/hand_session_fixtures.dart';
import '../../helpers/pose_fixtures.dart';

/// A pose source whose [dispose] can be held open, to prove the next camera
/// waits for it.
class _GatedPoseSource extends FakePoseSource {
  _GatedPoseSource(this.log, {this.gate});

  final List<String> log;
  final Completer<void>? gate;

  @override
  Future<void> dispose() async {
    log.add('pose dispose start');
    await gate?.future;
    await super.dispose();
    log.add('pose dispose end');
  }
}

class _LoggedHandSource extends FakeHandSource {
  _LoggedHandSource(this.log, {super.failure});

  final List<String> log;

  @override
  Future<void> initialize() async {
    log.add('hand initialize');
    await super.initialize();
  }
}

class _Harness {
  final log = <String>[];
  final poseSources = <FakePoseSource>[];
  final handSources = <FakeHandSource>[];
  final exporter = FakeCsvExporter();
  Completer<void>? poseGate;
  Failure? handFailure;

  FakePoseSource createPose() {
    // Only the first pose camera is held open; later ones close at once.
    final source = _GatedPoseSource(
      log,
      gate: poseSources.isEmpty ? poseGate : null,
    );
    poseSources.add(source);
    return source;
  }

  FakeHandSource createHand() {
    final source = _LoggedHandSource(log, failure: handFailure);
    handSources.add(source);
    return source;
  }

  FakePoseSource get pose => poseSources.last;
  FakeHandSource get hand => handSources.last;
}

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<_Harness> _pump(WidgetTester tester, [_Harness? harness]) async {
  _phoneSize(tester);
  final h = harness ?? _Harness();
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: TestModePage(
        createSource: h.createPose,
        createHandSource: h.createHand,
        createExporter: () => h.exporter,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return h;
}

/// Closing a cubit awaits `StreamSubscription.cancel()`, whose future lives in
/// the root zone and never advances under the test's fake clock. `runAsync`
/// lets those real events run, then the frame is pumped.
Future<void> _flush(WidgetTester tester) async {
  await tester.runAsync(pumpEventQueue);
  await tester.pump();
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pump();
  await tester.tap(find.text(text));
  await _flush(tester);
}

Future<void> _sendHand(
  WidgetTester tester,
  _Harness h,
  List<HandPoint>? points,
  int ms,
) async {
  h.hand.add(
    handFrame(
      points,
      timestamp: DateTime(2026).add(Duration(milliseconds: ms)),
    ),
  );
  await _flush(tester);
}

Future<void> _openHandEngine(WidgetTester tester) async {
  await _tap(tester, 'Tangan');
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opens on the body engine with a Tubuh/Tangan selector', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.byType(SegmentedButton<TestEngine>), findsOneWidget);
    expect(find.text('Tubuh'), findsOneWidget);
    expect(find.text('Tangan'), findsOneWidget);
    expect(find.text('Sudut mentah'), findsOneWidget);
  });

  testWidgets('the selector is a full 56 dp touch target', (tester) async {
    await _pump(tester);

    final box = tester.getSize(find.byType(SegmentedButton<TestEngine>));

    expect(box.height, greaterThanOrEqualTo(56));
  });

  testWidgets('the hand camera opens only after the body camera is closed', (
    tester,
  ) async {
    final h = _Harness()..poseGate = Completer<void>();
    await _pump(tester, h);

    await _tap(tester, 'Tangan');

    expect(h.log, ['pose dispose start']);
    expect(find.text('Sudut mentah'), findsNothing);

    h.poseGate!.complete();
    await _flush(tester);
    await tester.pumpAndSettle();

    expect(h.log, [
      'pose dispose start',
      'pose dispose end',
      'hand initialize',
    ]);
    expect(find.text('Tekukan jari'), findsOneWidget);
  });

  testWidgets('switching back closes the hand camera before the body one', (
    tester,
  ) async {
    final h = await _pump(tester);
    await _openHandEngine(tester);
    h.log.clear();

    await _tap(tester, 'Tubuh');
    await tester.pumpAndSettle();

    expect(h.hand.disposed, isTrue);
    expect(h.poseSources, hasLength(2));
    expect(find.text('Sudut mentah'), findsOneWidget);
  });

  testWidgets('the hand engine shows live readings', (tester) async {
    final h = await _pump(tester);
    await _openHandEngine(tester);

    await _sendHand(tester, h, fist(), 0);

    expect(find.text('Tekukan jari'), findsOneWidget);
    expect(find.text('90.0°'), findsOneWidget);
    expect(find.text('Label aktif: belum ada'), findsOneWidget);
  });

  testWidgets('records hand frames and exports a hand CSV', (tester) async {
    final h = await _pump(tester);
    await _openHandEngine(tester);

    await _tap(tester, 'Mulai rekam');
    await _sendHand(tester, h, openHand(), 0);
    await _sendHand(tester, h, fist(), 100);
    expect(find.textContaining('Baris terekam: 2'), findsOneWidget);

    await _tap(tester, 'Berhenti rekam');
    await _tap(tester, 'Ekspor CSV');

    expect(h.exporter.csv, startsWith(testCsvHeader));
    final rows = h.exporter.csv!.trim().split('\n');
    expect(rows, hasLength(3));
    expect(rows[1].split(',')[3], 'hand');
    expect(rows[2].split(',')[5], 'openCloseScore');
  });

  testWidgets('the manual field names the unit of the chosen exercise', (
    tester,
  ) async {
    await _pump(tester);
    await _openHandEngine(tester);
    expect(find.text('Sudut ukur manual (derajat)'), findsOneWidget);

    await _tap(tester, 'Sentuh Jari dengan Ibu Jari');

    expect(find.text('Nilai ukur manual (%)'), findsOneWidget);
    expect(find.text('Sudut ukur manual (derajat)'), findsNothing);
  });

  testWidgets('a hand label is shown with its unit and cleared on switching', (
    tester,
  ) async {
    await _pump(tester);
    await _openHandEngine(tester);

    await tester.enterText(find.byType(TextFormField), '45,5');
    await _tap(tester, 'Terapkan');
    expect(find.text('Label aktif: 45.5°'), findsOneWidget);

    await _tap(tester, 'Sentuh Jari dengan Ibu Jari');

    expect(find.text('Label aktif: belum ada'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).controller?.text,
      isEmpty,
    );
  });

  testWidgets('the engine cannot be switched while recording', (tester) async {
    await _pump(tester);
    await _openHandEngine(tester);

    await _tap(tester, 'Mulai rekam');

    final selector = tester.widget<SegmentedButton<TestEngine>>(
      find.byType(SegmentedButton<TestEngine>),
    );
    expect(selector.onSelectionChanged, isNull);
  });

  testWidgets('exercise and side are locked while recording a hand', (
    tester,
  ) async {
    await _pump(tester);
    await _openHandEngine(tester);

    await _tap(tester, 'Mulai rekam');

    final chip = tester.widget<ChoiceChip>(find.byType(ChoiceChip).last);
    expect(chip.onSelected, isNull);
    final side = tester.widget<SegmentedButton<BodySide>>(
      find.byType(SegmentedButton<BodySide>),
    );
    expect(side.onSelectionChanged, isNull);
  });

  testWidgets('a hand camera failure keeps the selector so you can go back', (
    tester,
  ) async {
    final h = _Harness()
      ..handFailure = const CameraFailure(
        'Pengenal tangan tidak dapat dimulai.',
      );
    await _pump(tester, h);

    await _openHandEngine(tester);

    expect(find.text('Kamera tidak dapat dipakai'), findsOneWidget);
    expect(find.text('Pengenal tangan tidak dapat dimulai.'), findsOneWidget);

    await _tap(tester, 'Tubuh');
    await tester.pumpAndSettle();

    expect(find.text('Sudut mentah'), findsOneWidget);
  });

  testWidgets('leaving the page closes the active camera', (tester) async {
    final h = await _pump(tester);
    await _openHandEngine(tester);

    await tester.pumpWidget(const SizedBox());
    await _flush(tester);

    expect(h.hand.disposed, isTrue);
  });
}
