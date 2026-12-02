import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/hand/domain/hand_exercise.dart';
import 'package:bangkyt/features/hand/domain/hand_landmarks.dart';
import 'package:bangkyt/features/test_mode/domain/test_csv.dart';
import 'package:bangkyt/features/test_mode/presentation/cubit/hand_test_mode_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_csv_exporter.dart';
import '../../helpers/hand_fixtures.dart';
import '../../helpers/hand_session_fixtures.dart';

final _t0 = DateTime(2026, 12, 3, 10);
DateTime _at(int ms) => _t0.add(Duration(milliseconds: ms));

void main() {
  late FakeHandSource source;
  late FakeCsvExporter exporter;
  late HandTestModeCubit cubit;

  setUp(() {
    source = FakeHandSource();
    exporter = FakeCsvExporter();
    cubit = HandTestModeCubit(
      source: source,
      exporter: exporter,
      clock: () => _t0,
    );
  });

  tearDown(() => cubit.close());

  HandTestModeRunning running() => cubit.state as HandTestModeRunning;

  Future<void> sendHand(
    List<HandPoint>? points,
    int ms, {
    BodySide side = BodySide.left,
    double score = 0.9,
  }) async {
    source.add(handFrame(points, side: side, score: score, timestamp: _at(ms)));
    await pumpEventQueue();
  }

  List<String> row(int index) =>
      exporter.csv!.trim().split('\n')[index].split(',');

  test('starts running once the camera opens', () async {
    expect(cubit.state, isA<HandTestModeInitializing>());

    await cubit.start();

    expect(running().recording, isFalse);
    expect(running().recordedRows, 0);
    expect(running().exercise.id, 'hand_open_close');
  });

  test('reports a camera failure', () async {
    final failing = HandTestModeCubit(
      source: FakeHandSource(failure: const CameraFailure('tidak bisa')),
      exporter: exporter,
    );
    addTearDown(failing.close);

    await failing.start();

    expect((failing.state as HandTestModeFailed).failure.message, 'tidak bisa');
  });

  test('shows the live metric and fps without recording', () async {
    await cubit.start();

    for (var i = 0; i < 11; i++) {
      await sendHand(fist(), i * 100);
    }

    expect(running().analysis.metric, closeTo(90, 1e-6));
    expect(running().fps, closeTo(10, 1e-6));
    expect(running().recordedRows, 0);
  });

  test('passes through the source diagnostics', () async {
    source
      ..droppedFrames = 7
      ..conversionMs = 4.5;
    await cubit.start();

    await sendHand(openHand(), 0);

    expect(running().droppedFrames, 7);
    expect(running().conversionMs, 4.5);
  });

  test('records one row per frame with the measured values', () async {
    await cubit.start();
    cubit.startRecording();

    await sendHand(openHand(), 1000);
    await sendHand(fist(), 1100);

    expect(running().recording, isTrue);
    expect(running().recordedRows, 2);

    cubit.stopRecording();
    expect(await cubit.exportCsv(), isNull);

    expect(exporter.csv!.trim().split('\n'), hasLength(3));
    final first = row(1);
    expect(first[0], '0'); // relative to the first recorded frame
    expect(first[2], 'hand_open_close');
    expect(first[3], 'hand');
    expect(first[4], 'left');
    expect(first[5], 'openCloseScore');
    expect(first[6], '0.00');
    expect(first[8], '1'); // rep 1 in progress
    expect(first[10], 'n/a'); // hands have no compensation checks
    expect(first[11], '0.900'); // the handedness score

    final second = row(2);
    expect(second[0], '100');
    expect(second[6], '90.00');
    expect(second[7], 'active');
    expect(second[9], '1'); // 90 is inside the 55-110 target
  });

  test('a frame with no hand still gets a row with blank values', () async {
    await cubit.start();
    cubit.startRecording();

    await sendHand(null, 0);

    cubit.stopRecording();
    await cubit.exportCsv();
    final cells = row(1);

    expect(cells[6], isEmpty); // metric_value
    expect(cells[9], isEmpty); // in_target
    expect(cells[11], isEmpty); // min_landmark_confidence
  });

  test('a hand on the other side counts as no hand', () async {
    await cubit.start();
    cubit.startRecording();

    await sendHand(fist(), 0, side: BodySide.right);

    cubit.stopRecording();
    await cubit.exportCsv();

    expect(row(1)[6], isEmpty);
  });

  test('stamps the ground truth on rows until it changes', () async {
    await cubit.start();
    cubit.startRecording();

    await sendHand(fist(), 0);
    cubit.setGroundTruth(80);
    await sendHand(fist(), 100);
    cubit.setGroundTruth(null);
    await sendHand(fist(), 200);

    cubit.stopRecording();
    await cubit.exportCsv();
    final rows = exporter.csv!.trim().split('\n').skip(1).toList();

    expect(rows.map((r) => r.split(',').last), ['', '80', '']);
  });

  test('the thumb exercise records its own metric name', () async {
    await cubit.start();
    final thumb = handExercises.firstWhere((e) => e.id == 'thumb_opposition');

    cubit.selectExercise(thumb);
    cubit.startRecording();
    await sendHand(openHand(), 0);
    cubit.stopRecording();
    await cubit.exportCsv();

    expect(row(1)[2], 'thumb_opposition');
    expect(row(1)[5], 'thumbCloseness');
  });

  test('exercise and side cannot change while recording', () async {
    await cubit.start();
    final thumb = handExercises.firstWhere((e) => e.id == 'thumb_opposition');

    cubit.startRecording();
    cubit.selectSide(BodySide.right);
    cubit.selectExercise(thumb);
    expect(running().side, BodySide.left);
    expect(running().exercise.id, 'hand_open_close');

    cubit.stopRecording();
    cubit.selectSide(BodySide.right);
    cubit.selectExercise(thumb);
    expect(running().side, BodySide.right);
    expect(running().exercise.id, 'thumb_opposition');
  });

  test('changing the exercise keeps the chosen side', () async {
    await cubit.start();
    cubit.selectSide(BodySide.right);
    final thumb = handExercises.firstWhere((e) => e.id == 'thumb_opposition');

    cubit.selectExercise(thumb);

    expect(running().side, BodySide.right);
    expect(running().repCount, 0);
  });

  test(
    'changing the exercise clears the manual label (unit differs)',
    () async {
      await cubit.start();
      cubit.setGroundTruth(80);
      expect(running().groundTruth, 80);
      final thumb = handExercises.firstWhere((e) => e.id == 'thumb_opposition');

      cubit.selectExercise(thumb);

      expect(running().groundTruth, isNull);
    },
  );

  test('exports under the shared file name with the session id', () async {
    await cubit.start();
    cubit.startRecording();
    await sendHand(fist(), 0);
    cubit.stopRecording();

    await cubit.exportCsv();

    expect(exporter.fileName, testCsvFileName(running().sessionId!));
    expect(exporter.csv, startsWith(testCsvHeader));
  });

  test('export without data returns a failure and shares nothing', () async {
    await cubit.start();

    final failure = await cubit.exportCsv();

    expect(failure, isA<StorageFailure>());
    expect(exporter.csv, isNull);
  });

  test('export passes on the exporter failure', () async {
    final failing = HandTestModeCubit(
      source: source,
      exporter: FakeCsvExporter(failure: const StorageFailure('penuh')),
    );
    addTearDown(failing.close);
    await failing.start();
    failing.startRecording();
    await sendHand(fist(), 0);

    expect((await failing.exportCsv())?.message, 'penuh');
  });

  test('recording stops by itself at the row cap', () async {
    final capped = HandTestModeCubit(
      source: source,
      exporter: exporter,
      maxRows: 3,
    );
    addTearDown(capped.close);
    await capped.start();
    capped.startRecording();

    for (var i = 0; i < 5; i++) {
      await sendHand(fist(), i * 100);
    }

    final state = capped.state as HandTestModeRunning;
    expect(state.recording, isFalse);
    expect(state.recordedRows, 3);
  });

  test('disposes the source on close', () async {
    await cubit.start();

    await cubit.close();

    expect(source.disposed, isTrue);
  });
}
