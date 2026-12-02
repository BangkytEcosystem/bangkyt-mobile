import 'dart:async';

import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/core/utils/fps_meter.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/exercise/domain/rep_counter.dart';
import 'package:bangkyt/features/hand/domain/hand_analyzer.dart';
import 'package:bangkyt/features/hand/domain/hand_exercise.dart';
import 'package:bangkyt/services/hand_detection_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'hand_session_state.dart';

/// Runs one hand exercise on one hand: frames in, metric and reps out.
/// Only in-memory values are kept.
class HandSessionCubit extends Cubit<HandSessionState> {
  HandSessionCubit({
    required this.source,
    required this.exercise,
    BodySide side = BodySide.left,
  }) : _analyzer = HandAnalyzer(exercise: exercise, side: side),
       super(const HandSessionInitializing());

  final HandSource source;
  final HandExercise exercise;

  final HandAnalyzer _analyzer;
  final FpsMeter _fps = FpsMeter();
  StreamSubscription<HandFrame>? _subscription;

  Future<void> start() async {
    try {
      await source.initialize();
    } on Failure catch (failure) {
      emit(HandSessionFailed(failure));
      return;
    }
    emit(
      HandSessionRunning(
        side: _analyzer.side,
        analysis: _analyzer.analyze(const []),
      ),
    );
    _subscription = source.frames.listen(_onFrame);
  }

  void selectSide(BodySide side) {
    if (side == _analyzer.side) return;
    _analyzer.selectSide(side);
    emit(HandSessionRunning(side: side, analysis: _analyzer.analyze(const [])));
  }

  void _onFrame(HandFrame frame) {
    emit(
      HandSessionRunning(
        side: _analyzer.side,
        frame: frame,
        analysis: _analyzer.analyze(frame.hands),
        fps: _fps.tick(frame.timestamp),
        droppedFrames: source.droppedFrames,
        conversionMs: source.conversionMs,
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
