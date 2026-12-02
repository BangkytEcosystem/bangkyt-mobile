import 'package:bangkyt/core/widgets/_widgets.dart';
import 'package:bangkyt/features/debug/presentation/pages/_pages.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/exercise/presentation/pages/_pages.dart';
import 'package:bangkyt/features/home/presentation/pages/_pages.dart';
import 'package:bangkyt/features/test_mode/presentation/pages/_pages.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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
      builder: (context, state) {
        final id = state.pathParameters['id'];
        final exercise = poseExercises.where((e) => e.id == id).firstOrNull;
        if (exercise == null) {
          return const Scaffold(
            appBar: MainAppBar(title: 'Latihan', showBack: true),
            body: EmptyState(title: 'Latihan tidak ditemukan'),
          );
        }
        return SessionPage(exercise: exercise);
      },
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
