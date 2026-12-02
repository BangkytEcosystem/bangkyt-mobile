import 'dart:async';

import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/core/utils/fps_meter.dart';
import 'package:bangkyt/features/exercise/domain/compensation_checker.dart';
import 'package:bangkyt/features/exercise/domain/pose_analyzer.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/test_mode/domain/test_csv.dart';
import 'package:bangkyt/features/test_mode/domain/test_frame_record.dart';
import 'package:bangkyt/services/csv_exporter.dart';
import 'package:bangkyt/services/pose_detection_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'test_mode_state.dart';

/// Hidden study screen logic: measures like the session screen, optionally
/// records one row per frame in memory, and exports the CSV on request.
/// Rows hold measured values only (no landmark coordinates, no images).
class TestModeCubit extends Cubit<TestModeState> {
  TestModeCubit({
    required this.source,
    required this.exporter,
    PoseExercise? exercise,
    this.clock = DateTime.now,
    this.maxRows = 60000,
  }) : _exercise = exercise ?? poseExercises.first,
       super(const TestModeInitializing()) {
    _analyzer = PoseAnalyzer(exercise: _exercise);
    _analysis = _analyzer.analyze(null);
  }

  final PoseSource source;
  final CsvExporter exporter;
  final DateTime Function() clock;

  /// Recording stops by itself here (about 33 minutes at 30 fps) so memory
  /// stays bounded.
  final int maxRows;

  PoseExercise _exercise;
  late PoseAnalyzer _analyzer;
  late PoseAnalysis _analysis;
  final FpsMeter _fps = FpsMeter();
  PoseFrame? _frame;
  double? _groundTruth;

  bool _recording = false;
  String? _sessionId;
  DateTime? _recordingStart;
  final List<TestFrameRecord> _rows = [];

  StreamSubscription<PoseFrame>? _subscription;

  Future<void> start() async {
    try {
      await source.initialize();
    } on Failure catch (failure) {
      emit(TestModeFailed(failure));
      return;
    }
    _publish();
    _subscription = source.frames.listen(_onFrame);
  }

  /// Ignored while recording so one recording is one exercise and side.
  void selectExercise(PoseExercise exercise) {
    if (_recording || exercise.id == _exercise.id) return;
    final side = _analyzer.side;
    _exercise = exercise;
    _analyzer = PoseAnalyzer(exercise: exercise, side: side);
    _analysis = _analyzer.analyze(null);
    _publish();
  }

  void selectSide(BodySide side) {
    if (_recording || side == _analyzer.side) return;
    _analyzer.selectSide(side);
    _analysis = _analyzer.analyze(null);
    _publish();
  }

  /// Sets or clears (null) the manually measured angle.
  void setGroundTruth(double? angle) {
    _groundTruth = angle;
    _publish();
  }

  void startRecording() {
    if (_recording) return;
    final now = clock();
    _sessionId = now.millisecondsSinceEpoch.toRadixString(36);
    _recordingStart = null;
    _rows.clear();
    _recording = true;
    _publish();
  }

  void stopRecording() {
    if (!_recording) return;
    _recording = false;
    _publish();
  }

  /// Shares the latest recording as CSV. Returns the failure to show, or
  /// null on success.
  Future<Failure?> exportCsv() async {
    final sessionId = _sessionId;
    if (sessionId == null || _rows.isEmpty) {
      return const StorageFailure('Belum ada data untuk diekspor.');
    }
    try {
      await exporter.export(
        fileName: 'bangkyt_test_$sessionId.csv',
        csv: buildTestCsv(_rows),
      );
    } on Failure catch (failure) {
      return failure;
    }
    return null;
  }

  void _onFrame(PoseFrame frame) {
    _frame = frame;
    _analysis = _analyzer.analyze(frame.pose);
    final fps = _fps.tick(frame.timestamp);

    if (_recording) {
      final start = _recordingStart ??= frame.timestamp;
      _rows.add(_recordFor(frame.timestamp.difference(start), fps));
      if (_rows.length >= maxRows) _recording = false;
    }
    _publish();
  }

  TestFrameRecord _recordFor(Duration sinceStart, double fps) {
    final analysis = _analysis;
    return TestFrameRecord(
      timestampMs: sinceStart.inMilliseconds,
      sessionId: _sessionId!,
      exerciseId: _exercise.id,
      engine: 'pose',
      side: _analyzer.side.name,
      metricName: _exercise.metricName(_analyzer.side),
      metricValue: analysis.metric,
      phase: analysis.phase.name,
      repIndex: analysis.repCount + 1,
      inTarget: analysis.inTarget,
      compensationFlag: compensationLabel(analysis.compensation),
      minLandmarkConfidence: analysis.minLikelihood,
      fps: fps,
      groundTruthAngle: _groundTruth,
    );
  }

  void _publish() {
    emit(
      TestModeRunning(
        exercise: _exercise,
        side: _analyzer.side,
        analysis: _analysis,
        frame: _frame,
        fps: _fps.fps,
        recording: _recording,
        recordedRows: _rows.length,
        groundTruthAngle: _groundTruth,
        sessionId: _sessionId,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await source.dispose();
    return super.close();
  }
}

/// CSV text for the compensation flags: `none`, or names joined with `|`.
String compensationLabel(Set<Compensation> flags) {
  if (flags.isEmpty) return 'none';
  final names = flags.map(
    (flag) => switch (flag) {
      Compensation.shoulderElevation => 'shoulder_elevation',
      Compensation.trunkLean => 'trunk_lean',
    },
  );
  return (names.toList()..sort()).join('|');
}
