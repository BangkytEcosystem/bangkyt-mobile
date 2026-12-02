import 'dart:async';

import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/core/utils/fps_meter.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/hand/domain/hand_analyzer.dart';
import 'package:bangkyt/features/hand/domain/hand_exercise.dart';
import 'package:bangkyt/features/test_mode/domain/test_csv.dart';
import 'package:bangkyt/features/test_mode/domain/test_frame_record.dart';
import 'package:bangkyt/features/test_mode/domain/test_recorder.dart';
import 'package:bangkyt/services/csv_exporter.dart';
import 'package:bangkyt/services/hand_detection_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'hand_test_mode_state.dart';

/// Hidden study screen logic for the hand engine: measures like the hand
/// session screen, optionally records one row per frame in memory, and
/// exports the CSV on request. Rows hold measured values only (no landmark
/// coordinates, no images). The pose counterpart is `TestModeCubit`.
class HandTestModeCubit extends Cubit<HandTestModeState> {
  HandTestModeCubit({
    required this.source,
    required this.exporter,
    HandExercise? exercise,
    this.clock = DateTime.now,
    int maxRows = 60000,
  }) : _exercise = exercise ?? handExercises.first,
       _recorder = TestRecorder(maxRows: maxRows),
       super(const HandTestModeInitializing()) {
    _analyzer = HandAnalyzer(exercise: _exercise);
    _analysis = _analyzer.analyze(const []);
  }

  final HandSource source;
  final CsvExporter exporter;
  final DateTime Function() clock;

  HandExercise _exercise;
  late HandAnalyzer _analyzer;
  late HandAnalysis _analysis;
  final TestRecorder _recorder;
  final FpsMeter _fps = FpsMeter();
  HandFrame? _frame;
  double? _groundTruth;

  StreamSubscription<HandFrame>? _subscription;

  Future<void> start() async {
    try {
      await source.initialize();
    } on Failure catch (failure) {
      if (!isClosed) emit(HandTestModeFailed(failure));
      return;
    }
    // Closed while the camera was opening (the tester switched engine).
    if (isClosed) return;
    _publish();
    _subscription = source.frames.listen(_onFrame);
  }

  /// Ignored while recording so one recording is one exercise and side.
  /// The manual label is cleared: it is in the old exercise's unit.
  void selectExercise(HandExercise exercise) {
    if (_recorder.recording || exercise.id == _exercise.id) return;
    final side = _analyzer.side;
    _groundTruth = null;
    _exercise = exercise;
    _analyzer = HandAnalyzer(exercise: exercise, side: side);
    _analysis = _analyzer.analyze(const []);
    _publish();
  }

  void selectSide(BodySide side) {
    if (_recorder.recording || side == _analyzer.side) return;
    _analyzer.selectSide(side);
    _analysis = _analyzer.analyze(const []);
    _publish();
  }

  /// Sets or clears (null) the manually measured value.
  void setGroundTruth(double? value) {
    _groundTruth = value;
    _publish();
  }

  void startRecording() {
    if (_recorder.recording) return;
    _recorder.start(clock().millisecondsSinceEpoch.toRadixString(36));
    _publish();
  }

  void stopRecording() {
    if (!_recorder.recording) return;
    _recorder.stop();
    _publish();
  }

  /// Shares the latest recording as CSV. Returns the failure to show, or
  /// null on success.
  Future<Failure?> exportCsv() async {
    final sessionId = _recorder.sessionId;
    final csv = _recorder.toCsv();
    if (sessionId == null || csv == null) {
      return const StorageFailure('Belum ada data untuk diekspor.');
    }
    try {
      await exporter.export(fileName: testCsvFileName(sessionId), csv: csv);
    } on Failure catch (failure) {
      return failure;
    }
    return null;
  }

  void _onFrame(HandFrame frame) {
    _frame = frame;
    _analysis = _analyzer.analyze(frame.hands);
    final fps = _fps.tick(frame.timestamp);

    _recorder.add(
      frame.timestamp,
      (sessionId, timestampMs) => _recordFor(sessionId, timestampMs, fps),
    );
    _publish();
  }

  TestFrameRecord _recordFor(String sessionId, int timestampMs, double fps) {
    final analysis = _analysis;
    return TestFrameRecord(
      timestampMs: timestampMs,
      sessionId: sessionId,
      exerciseId: _exercise.id,
      engine: 'hand',
      side: _analyzer.side.name,
      metricName: _exercise.metric.csvName,
      metricValue: analysis.metric,
      phase: analysis.phase.name,
      repIndex: analysis.repCount + 1,
      inTarget: analysis.inTarget,
      // The hand engine has no compensation checks, so "none" would wrongly
      // read as "checked and clean".
      compensationFlag: 'n/a',
      // Hand landmarks carry no per-point confidence; the model's handedness
      // score is the only one available (a weak stand-in, see STATUS.md).
      minLandmarkConfidence: analysis.handednessScore,
      fps: fps,
      groundTruthAngle: _groundTruth,
    );
  }

  void _publish() {
    emit(
      HandTestModeRunning(
        exercise: _exercise,
        side: _analyzer.side,
        analysis: _analysis,
        frame: _frame,
        fps: _fps.fps,
        droppedFrames: source.droppedFrames,
        conversionMs: source.conversionMs,
        recording: _recorder.recording,
        recordedRows: _recorder.rowCount,
        groundTruth: _groundTruth,
        sessionId: _recorder.sessionId,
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
