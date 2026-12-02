import 'package:bangkyt/features/test_mode/domain/test_frame_record.dart';

/// CLAUDE.md section 8 columns, in order, plus `ground_truth_angle` at the
/// end (the spec has no column for the label the accuracy study needs).
const String testCsvHeader =
    'timestamp_ms,session_id,exercise_id,engine,side,metric_name,'
    'metric_value,phase,rep_index,in_target,compensation_flag,'
    'min_landmark_confidence,fps,ground_truth_angle';

/// Start of every exported file name. The exporter also uses it to find and
/// delete the previous export, so the two must stay the same string.
const String testCsvFilePrefix = 'bangkyt_test_';

String testCsvFileName(String sessionId) => '$testCsvFilePrefix$sessionId.csv';

String buildTestCsv(Iterable<TestFrameRecord> records) {
  final buffer = StringBuffer()..write('$testCsvHeader\n');
  for (final r in records) {
    buffer
      ..write(
        [
          r.timestampMs.toString(),
          _text(r.sessionId),
          _text(r.exerciseId),
          _text(r.engine),
          _text(r.side),
          _text(r.metricName),
          _number(r.metricValue, 2),
          _text(r.phase),
          r.repIndex.toString(),
          r.inTarget == null ? '' : (r.inTarget! ? '1' : '0'),
          _text(r.compensationFlag),
          _number(r.minLandmarkConfidence, 3),
          _number(r.fps, 1),
          r.groundTruthAngle == null ? '' : _plain(r.groundTruthAngle!),
        ].join(','),
      )
      ..write('\n');
  }
  return buffer.toString();
}

String _number(double? value, int decimals) =>
    value == null ? '' : value.toStringAsFixed(decimals);

/// The tester's own number, written as typed precision (90, not 90.00).
String _plain(double value) =>
    value == value.roundToDouble() ? value.round().toString() : '$value';

String _text(String value) {
  if (!value.contains(RegExp('[,"\n\r]'))) return value;
  return '"${value.replaceAll('"', '""')}"';
}
