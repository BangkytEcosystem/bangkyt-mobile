import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:bangkyt/features/debug/presentation/pages/_pages.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/exercise/presentation/pages/_pages.dart';
import 'package:bangkyt/features/hand/domain/hand_exercise.dart';
import 'package:bangkyt/features/hand/presentation/pages/_pages.dart';
import 'package:bangkyt/features/home/presentation/pages/_pages.dart';
import 'package:bangkyt/features/test_mode/presentation/pages/_pages.dart';
import 'package:bangkyt/services/hand_detection_service.dart';
import 'package:bangkyt/services/pose_detection_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The screen for one exercise id: a pose session, a hand session or a
/// not-found message. Only one engine is ever created, because only one page
/// is built. The source factories exist so tests can avoid the real camera.
@visibleForTesting
Widget buildSessionRoute(
  String? id, {
  PoseSource Function() createPoseSource = PoseDetectionService.new,
  HandSource Function() createHandSource = HandDetectionService.new,
}) {
  final pose = poseExercises.where((e) => e.id == id).firstOrNull;
  if (pose != null) {
    return SessionPage(exercise: pose, createSource: createPoseSource);
  }
  final hand = handExercises.where((e) => e.id == id).firstOrNull;
  if (hand != null) {
    return HandSessionPage(exercise: hand, createSource: createHandSource);
  }
  return const Scaffold(
    appBar: MainAppBar(title: 'Latihan', showBack: true),
    body: EmptyState(title: 'Latihan tidak ditemukan'),
  );
}

final GoRouter router = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (context, state, child) => HomeShell(child: child),
      routes: [
        GoRoute(path: '/', builder: (context, state) => const HomePage()),
        // Placeholders until the history and profile screens exist.
        GoRoute(
          path: '/history',
          builder: (context, state) => const Scaffold(
            appBar: MainAppBar(title: 'Riwayat'),
            body: EmptyState(title: 'Belum tersedia'),
          ),
        ),
        GoRoute(
          path: '/profile',
          builder: (context, state) => const Scaffold(
            appBar: MainAppBar(title: 'Profil'),
            body: EmptyState(title: 'Belum tersedia'),
          ),
        ),
      ],
    ),
    // Full screen, no bottom nav.
    GoRoute(
      path: SessionPage.routePattern,
      builder: (context, state) =>
          buildSessionRoute(state.pathParameters['id']),
    ),
    // Hidden study screen; reachable in release builds on purpose.
    GoRoute(
      path: TestModePage.route,
      builder: (context, state) => const TestModePage(),
    ),
    // Debug builds only; the route does not exist in release.
    if (kDebugMode)
      GoRoute(
        path: WidgetShowcasePage.route,
        builder: (context, state) => const WidgetShowcasePage(),
      ),
  ],
);
