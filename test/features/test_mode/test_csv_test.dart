import 'package:bangkyt/features/test_mode/domain/test_csv.dart';
import 'package:bangkyt/features/test_mode/domain/test_frame_record.dart';
import 'package:flutter_test/flutter_test.dart';

TestFrameRecord _record({
  int timestampMs = 1500,
  String sessionId = 's1',
  double? metricValue = 72.456,
  bool? inTarget = true,
  String compensationFlag = 'none',
  double? minLandmarkConfidence = 0.91234,
  double fps = 28.46,
  double? groundTruthAngle,
  String metricName = 'leftShoulder',
}) {
  return TestFrameRecord(
    timestampMs: timestampMs,
    sessionId: sessionId,
    exerciseId: 'shoulder_flexion',
    engine: 'pose',
    side: 'left',
    metricName: metricName,
    metricValue: metricValue,
    phase: 'active',
    repIndex: 3,
    inTarget: inTarget,
    compensationFlag: compensationFlag,
    minLandmarkConfidence: minLandmarkConfidence,
    fps: fps,
    groundTruthAngle: groundTruthAngle,
  );
}

void main() {
  test('header lists the CLAUDE.md columns exactly, then ground truth', () {
    expect(
      testCsvHeader,
      'timestamp_ms,session_id,exercise_id,engine,side,metric_name,'
      'metric_value,phase,rep_index,in_target,compensation_flag,'
      'min_landmark_confidence,fps,ground_truth_angle',
    );
  });

  test('formats a full row', () {
    final csv = buildTestCsv([_record(groundTruthAngle: 90)]);

    expect(
      csv.split('\n')[1],
      '1500,s1,shoulder_flexion,pose,left,leftShoulder,72.46,active,3,1,none,'
      '0.912,28.5,90',
    );
  });

  test('leaves unavailable values empty', () {
    final csv = buildTestCsv([
      _record(metricValue: null, inTarget: null, minLandmarkConfidence: null),
    ]);

    expect(
      csv.split('\n')[1],
      '1500,s1,shoulder_flexion,pose,left,leftShoulder,,active,3,,none,,28.5,',
    );
  });

  test('writes in-target as 1 or 0', () {
    final csv = buildTestCsv([_record(inTarget: false)]);

    expect(csv.split('\n')[1].split(',')[9], '0');
  });

  test('quotes fields that contain commas or quotes', () {
    final csv = buildTestCsv([
      _record(sessionId: 'a,b', metricName: 'say "hi"'),
    ]);

    final row = csv.split('\n')[1];
    expect(row, contains('"a,b"'));
    expect(row, contains('"say ""hi"""'));
  });

  test('header only when there are no records, one line per record', () {
    expect(buildTestCsv(const []), '$testCsvHeader\n');
    expect(
      buildTestCsv([_record(), _record(timestampMs: 1533)]).trim().split('\n'),
      hasLength(3),
    );
  });
}
