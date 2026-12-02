import 'dart:async';

import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/features/exercise/domain/compensation_checker.dart';
import 'package:bangkyt/features/exercise/domain/pose_analyzer.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/exercise/domain/rep_counter.dart';
import 'package:bangkyt/services/pose_detection_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'session_state.dart';

/// Runs one exercise on one side: pose frames in, angle, reps and
/// compensation flags out. Only in-memory values are kept.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required this.source,
    required this.exercise,
    BodySide side = BodySide.left,
    CompensationChecker? compensationChecker,
  }) : _analyzer = PoseAnalyzer(
         exercise: exercise,
         side: side,
         compensationChecker: compensationChecker,
       ),
       super(const SessionInitializing());

  final PoseSource source;
  final PoseExercise exercise;

  final PoseAnalyzer _analyzer;
  StreamSubscription<PoseFrame>? _subscription;

  Future<void> start() async {
    try {
      await source.initialize();
    } on Failure catch (failure) {
      emit(SessionFailed(failure));
      return;
    }
    emit(
      SessionRunning(side: _analyzer.side, analysis: _analyzer.analyze(null)),
    );
    _subscription = source.frames.listen(_onFrame);
  }

  void selectSide(BodySide side) {
    if (side == _analyzer.side) return;
    _analyzer.selectSide(side);
    emit(SessionRunning(side: side, analysis: _analyzer.analyze(null)));
  }

  void _onFrame(PoseFrame frame) {
    emit(
      SessionRunning(
        side: _analyzer.side,
        frame: frame,
        analysis: _analyzer.analyze(frame.pose),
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
