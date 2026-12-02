import 'dart:async';

import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/core/utils/angle_calculator.dart';
import 'package:bangkyt/features/exercise/domain/compensation_checker.dart';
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
  }) : _checker = compensationChecker ?? CompensationChecker(),
       _counter = RepCounter(
         restBelow: exercise.restBelow,
         activeAbove: exercise.activeAbove,
       ),
       super(const SessionInitializing()) {
    _side = side;
  }

  final PoseSource source;
  final PoseExercise exercise;

  final CompensationChecker _checker;
  final RepCounter _counter;
  late BodySide _side;
  StreamSubscription<PoseFrame>? _subscription;

  Future<void> start() async {
    try {
      await source.initialize();
    } on Failure catch (failure) {
      emit(SessionFailed(failure));
      return;
    }
    emit(SessionRunning(side: _side));
    _subscription = source.frames.listen(_onFrame);
  }

  void selectSide(BodySide side) {
    if (side == _side) return;
    _side = side;
    _counter.reset();
    emit(SessionRunning(side: side, baselineReady: _checker.baselineReady));
  }

  void _onFrame(PoseFrame frame) {
    final pose = frame.pose;
    if (pose == null) {
      emit(
        SessionRunning(
          side: _side,
          frame: frame,
          repCount: _counter.repCount,
          phase: _counter.phase,
          baselineReady: _checker.baselineReady,
        ),
      );
      return;
    }

    final angle = computeAllCatalogAngles(
      pose.landmarks,
    )[exercise.angleName(_side)];
    final metric = angle == null ? null : exercise.metricFrom(angle);
    _counter.update(metric);
    final compensation = _checker.check(pose.landmarks);

    emit(
      SessionRunning(
        side: _side,
        frame: frame,
        angle: angle,
        metric: metric,
        repCount: _counter.repCount,
        phase: _counter.phase,
        frameOk: angle != null && compensation.trunkLeanDegrees != null,
        compensation: compensation.flags,
        baselineReady: compensation.baselineReady,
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
