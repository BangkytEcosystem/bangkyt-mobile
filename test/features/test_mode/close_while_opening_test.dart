import 'dart:async';

import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/features/test_mode/presentation/cubit/hand_test_mode_cubit.dart';
import 'package:bangkyt/features/test_mode/presentation/cubit/test_mode_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_csv_exporter.dart';
import '../../helpers/hand_session_fixtures.dart';
import '../../helpers/pose_fixtures.dart';

/// The engine selector is visible while a camera is still opening, so a tester
/// can switch away before `start()` finishes. The late result must be dropped.
class _SlowPoseSource extends FakePoseSource {
  _SlowPoseSource({super.failure});

  final opened = Completer<void>();

  @override
  Future<void> initialize() async {
    await opened.future;
    await super.initialize();
  }
}

class _SlowHandSource extends FakeHandSource {
  _SlowHandSource({super.failure});

  final opened = Completer<void>();

  @override
  Future<void> initialize() async {
    await opened.future;
    await super.initialize();
  }
}

void main() {
  group('pose Test Mode', () {
    test('closing before the camera opens leaves no error behind', () async {
      final source = _SlowPoseSource();
      final cubit = TestModeCubit(source: source, exporter: FakeCsvExporter());

      final starting = cubit.start();
      await cubit.close();
      source.opened.complete();

      await starting; // must complete normally
      expect(source.disposed, isTrue);
    });

    test('a camera failure after closing is also dropped', () async {
      final source = _SlowPoseSource(failure: const CameraFailure('x'));
      final cubit = TestModeCubit(source: source, exporter: FakeCsvExporter());

      final starting = cubit.start();
      await cubit.close();
      source.opened.complete();

      await starting;
    });
  });

  group('hand Test Mode', () {
    test('closing before the camera opens leaves no error behind', () async {
      final source = _SlowHandSource();
      final cubit = HandTestModeCubit(
        source: source,
        exporter: FakeCsvExporter(),
      );

      final starting = cubit.start();
      await cubit.close();
      source.opened.complete();

      await starting;
      expect(source.disposed, isTrue);
    });

    test('a camera failure after closing is also dropped', () async {
      final source = _SlowHandSource(failure: const CameraFailure('x'));
      final cubit = HandTestModeCubit(
        source: source,
        exporter: FakeCsvExporter(),
      );

      final starting = cubit.start();
      await cubit.close();
      source.opened.complete();

      await starting;
    });
  });
}
