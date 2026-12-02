import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/features/exercise/domain/compensation_checker.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/test_mode/presentation/cubit/test_mode_cubit.dart';
import 'package:bangkyt/services/csv_exporter.dart';
import 'package:bangkyt/services/pose_detection_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pose_fixtures.dart';

class FakeCsvExporter implements CsvExporter {
  FakeCsvExporter({this.failure});

  final Failure? failure;
  String? fileName;
  String? csv;

  @override
  Future<void> export({required String fileName, required String csv}) async {
    if (failure != null) throw failure!;
    this.fileName = fileName;
    this.csv = csv;
  }
}

final _t0 = DateTime(2026, 12, 2, 10);
DateTime _at(int ms) => _t0.add(Duration(milliseconds: ms));

void main() {
  late FakePoseSource source;
  late FakeCsvExporter exporter;
  late TestModeCubit cubit;

  setUp(() {
    source = FakePoseSource();
    exporter = FakeCsvExporter();
    cubit = TestModeCubit(source: source, exporter: exporter, clock: () => _t0);
  });

  tearDown(() => cubit.close());

  TestModeRunning running() => cubit.state as TestModeRunning;

  Future<void> send(PoseFrame frame) async {
    source.add(frame);
    await pumpEventQueue();
  }

  Future<void> sendDegrees(double degrees, int ms) =>
      send(poseFrame(leftDegrees: degrees, timestamp: _at(ms)));

  test('starts running once the camera opens', () async {
    expect(cubit.state, isA<TestModeInitializing>());

    await cubit.start();

    expect(running().recording, isFalse);
    expect(running().recordedRows, 0);
  });

  test('reports a camera failure', () async {
    final failing = TestModeCubit(
      source: FakePoseSource(failure: const CameraFailure('tidak bisa')),
      exporter: exporter,
    );
    addTearDown(failing.close);

    await failing.start();

    expect((failing.state as TestModeFailed).failure.message, 'tidak bisa');
  });

  test('shows live readings and fps without recording', () async {
    await cubit.start();

    for (var i = 0; i < 11; i++) {
      await sendDegrees(40, i * 100);
    }

    expect(running().analysis.angle, closeTo(40, 1e-6));
    expect(running().fps, closeTo(10, 1e-6));
    expect(running().recordedRows, 0);
  });

  test('records one row per frame with the measured values', () async {
    await cubit.start();
    cubit.startRecording();

    await sendDegrees(10, 1000);
    await sendDegrees(90, 1100);

    expect(running().recording, isTrue);
    expect(running().recordedRows, 2);

    cubit.stopRecording();
    final failure = await cubit.exportCsv();
    expect(failure, isNull);

    final lines = exporter.csv!.trim().split('\n');
    expect(lines, hasLength(3));
    final first = lines[1].split(',');
    expect(first[0], '0'); // relative to the first recorded frame
    expect(first[2], 'shoulder_flexion');
    expect(first[3], 'pose');
    expect(first[4], 'left');
    expect(first[5], 'leftShoulder');
    expect(first[6], '10.00');
    expect(first[8], '1'); // rep 1 in progress
    expect(first[10], 'none');
    expect(first[11], '0.900');

    final second = lines[2].split(',');
    expect(second[0], '100');
    expect(second[7], 'active');
    expect(second[9], '1'); // 90 is inside the target range
  });

  test('stamps the ground truth on rows until it changes', () async {
    await cubit.start();
    cubit.startRecording();

    await sendDegrees(40, 0);
    cubit.setGroundTruth(45);
    await sendDegrees(40, 100);
    cubit.setGroundTruth(null);
    await sendDegrees(40, 200);

    cubit.stopRecording();
    await cubit.exportCsv();
    final rows = exporter.csv!.trim().split('\n').skip(1).toList();

    expect(rows.map((r) => r.split(',').last), ['', '45', '']);
  });

  test('rows for frames with nobody keep a blank metric', () async {
    await cubit.start();
    cubit.startRecording();

    await send(noPersonFrame(timestamp: _at(0)));

    cubit.stopRecording();
    await cubit.exportCsv();
    final cells = exporter.csv!.trim().split('\n')[1].split(',');

    expect(cells[6], isEmpty); // metric_value
    expect(cells[9], isEmpty); // in_target
    expect(cells[11], isEmpty); // min_landmark_confidence
  });

  test('records compensation flags by name', () async {
    await cubit.start();
    cubit.startRecording();

    await send(poseFrame(leftDegrees: 10, leanDegrees: 25, timestamp: _at(0)));

    cubit.stopRecording();
    await cubit.exportCsv();

    expect(exporter.csv!.split('\n')[1].split(',')[10], 'trunk_lean');
  });

  test('a new recording starts a fresh session and clears old rows', () async {
    await cubit.start();
    cubit.startRecording();
    await sendDegrees(10, 0);
    cubit.stopRecording();
    expect(running().recordedRows, 1);

    cubit.startRecording();

    expect(running().recordedRows, 0);
    expect(running().recording, isTrue);
    expect(running().sessionId, isNotNull);
  });

  test('exports under a file name with the session id', () async {
    await cubit.start();
    cubit.startRecording();
    await sendDegrees(10, 0);
    cubit.stopRecording();

    await cubit.exportCsv();

    expect(exporter.fileName, 'bangkyt_test_${running().sessionId}.csv');
  });

  test('export without data returns a failure and shares nothing', () async {
    await cubit.start();

    final failure = await cubit.exportCsv();

    expect(failure, isA<StorageFailure>());
    expect(exporter.csv, isNull);
  });

  test('export passes on the exporter failure', () async {
    final failing = TestModeCubit(
      source: source,
      exporter: FakeCsvExporter(failure: const StorageFailure('penuh')),
    );
    addTearDown(failing.close);
    await failing.start();
    failing.startRecording();
    await sendDegrees(10, 0);

    final failure = await failing.exportCsv();

    expect(failure?.message, 'penuh');
  });

  test('exercise and side cannot change while recording', () async {
    await cubit.start();
    final elbow = poseExercises.firstWhere((e) => e.id == 'elbow_flexion');

    cubit.startRecording();
    cubit.selectSide(BodySide.right);
    cubit.selectExercise(elbow);
    expect(running().side, BodySide.left);
    expect(running().exercise.id, 'shoulder_flexion');

    cubit.stopRecording();
    cubit.selectSide(BodySide.right);
    cubit.selectExercise(elbow);
    expect(running().side, BodySide.right);
    expect(running().exercise.id, 'elbow_flexion');
  });

  test('recording stops by itself at the row cap', () async {
    final capped = TestModeCubit(
      source: source,
      exporter: exporter,
      maxRows: 3,
    );
    addTearDown(capped.close);
    await capped.start();
    capped.startRecording();

    for (var i = 0; i < 5; i++) {
      await sendDegrees(10, i * 100);
    }

    final state = capped.state as TestModeRunning;
    expect(state.recording, isFalse);
    expect(state.recordedRows, 3);
  });

  test('compensationLabel joins sorted names', () {
    expect(compensationLabel({}), 'none');
    expect(
      compensationLabel({
        Compensation.trunkLean,
        Compensation.shoulderElevation,
      }),
      'shoulder_elevation|trunk_lean',
    );
  });
}
