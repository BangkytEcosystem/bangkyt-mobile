import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/core/themes/app_theme.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/test_mode/domain/test_csv.dart';
import 'package:bangkyt/features/test_mode/presentation/pages/_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_csv_exporter.dart';
import '../../helpers/pose_fixtures.dart';

class _Harness {
  _Harness(this.source, this.exporter);

  final FakePoseSource source;
  final FakeCsvExporter exporter;
}

/// A phone-sized surface so layout bugs show up (the default is 800x600).
void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<_Harness> _pump(
  WidgetTester tester, {
  FakePoseSource? source,
  FakeCsvExporter? exporter,
}) async {
  _phoneSize(tester);
  final harness = _Harness(
    source ?? FakePoseSource(),
    exporter ?? FakeCsvExporter(),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: TestModePage(
        createSource: () => harness.source,
        createExporter: () => harness.exporter,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

/// The stream event lands in a microtask after the first pump.
Future<void> _flush(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

Future<void> _send(
  WidgetTester tester,
  _Harness h,
  double degrees,
  int ms,
) async {
  h.source.add(
    poseFrame(
      leftDegrees: degrees,
      timestamp: DateTime(2026).add(Duration(milliseconds: ms)),
    ),
  );
  await _flush(tester);
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pump();
  await tester.tap(find.text(text));
  await _flush(tester);
}

void main() {
  testWidgets('shows live readings', (tester) async {
    final h = await _pump(tester);

    await _send(tester, h, 40, 0);

    expect(find.text('Sudut mentah'), findsOneWidget);
    expect(find.text('40.0'), findsWidgets);
    expect(find.text('Label aktif: belum ada'), findsOneWidget);
  });

  testWidgets('export is disabled until something was recorded', (
    tester,
  ) async {
    await _pump(tester);

    final button = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('Ekspor CSV'),
        matching: find.byType(OutlinedButton),
      ),
    );

    expect(button.onPressed, isNull);
  });

  testWidgets('records frames and exports the CSV', (tester) async {
    final h = await _pump(tester);

    await _tap(tester, 'Mulai rekam');
    await _send(tester, h, 10, 0);
    await _send(tester, h, 90, 100);
    expect(find.textContaining('Baris terekam: 2'), findsOneWidget);
    expect(find.text('Berhenti rekam'), findsOneWidget);

    await _tap(tester, 'Berhenti rekam');
    await _tap(tester, 'Ekspor CSV');

    expect(h.exporter.fileName, startsWith(testCsvFilePrefix));
    expect(h.exporter.csv, startsWith(testCsvHeader));
    expect(h.exporter.csv!.trim().split('\n'), hasLength(3));
  });

  testWidgets('applies and clears the ground-truth label', (tester) async {
    final h = await _pump(tester);

    await tester.enterText(find.byType(TextFormField), '45,5');
    await _tap(tester, 'Terapkan');
    expect(find.text('Label aktif: 45.5°'), findsOneWidget);

    await _tap(tester, 'Mulai rekam');
    await _send(tester, h, 10, 0);
    await _tap(tester, 'Berhenti rekam');
    await _tap(tester, 'Ekspor CSV');
    expect(h.exporter.csv!.split('\n')[1], endsWith(',45.5'));

    await _tap(tester, 'Hapus');
    expect(find.text('Label aktif: belum ada'), findsOneWidget);
  });

  testWidgets('rejects a label that is not a number', (tester) async {
    await _pump(tester);

    await tester.enterText(find.byType(TextFormField), 'abc');
    await _tap(tester, 'Terapkan');

    expect(find.text('Masukkan angka yang valid.'), findsOneWidget);
    expect(find.text('Label aktif: belum ada'), findsOneWidget);
  });

  testWidgets('locks exercise and side while recording', (tester) async {
    await _pump(tester);

    await _tap(tester, 'Mulai rekam');

    final chip = tester.widget<ChoiceChip>(find.byType(ChoiceChip).last);
    expect(chip.onSelected, isNull);
    final side = tester.widget<SegmentedButton<BodySide>>(
      find.byType(SegmentedButton<BodySide>),
    );
    expect(side.onSelectionChanged, isNull);
  });

  testWidgets('shows a message when the exporter fails', (tester) async {
    final h = await _pump(
      tester,
      exporter: FakeCsvExporter(
        failure: const StorageFailure('Penyimpanan penuh.'),
      ),
    );

    await _tap(tester, 'Mulai rekam');
    await _send(tester, h, 10, 0);
    await _tap(tester, 'Berhenti rekam');
    await _tap(tester, 'Ekspor CSV');

    expect(find.text('Penyimpanan penuh.'), findsOneWidget);
  });

  testWidgets('shows the failure when the camera cannot open', (tester) async {
    await _pump(
      tester,
      source: FakePoseSource(
        failure: const CameraFailure('Izin kamera belum diberikan.'),
      ),
    );

    expect(find.text('Kamera tidak dapat dipakai'), findsOneWidget);
    expect(find.text('Izin kamera belum diberikan.'), findsOneWidget);
  });
}
