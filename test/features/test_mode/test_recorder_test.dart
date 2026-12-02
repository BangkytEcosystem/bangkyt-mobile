import 'package:bangkyt/features/test_mode/domain/test_csv.dart';
import 'package:bangkyt/features/test_mode/domain/test_frame_record.dart';
import 'package:bangkyt/features/test_mode/domain/test_recorder.dart';
import 'package:flutter_test/flutter_test.dart';

final _t0 = DateTime(2026, 12, 3, 10);
DateTime _at(int ms) => _t0.add(Duration(milliseconds: ms));

TestFrameRecord _row(String sessionId, int timestampMs) => TestFrameRecord(
  timestampMs: timestampMs,
  sessionId: sessionId,
  exerciseId: 'x',
  engine: 'pose',
  side: 'left',
  metricName: 'm',
  phase: 'rest',
  repIndex: 1,
  compensationFlag: 'none',
  fps: 10,
);

void main() {
  test('ignores frames until recording starts', () {
    final recorder = TestRecorder();

    recorder.add(_at(0), _row);

    expect(recorder.recording, isFalse);
    expect(recorder.rowCount, 0);
    expect(recorder.sessionId, isNull);
  });

  test('stamps rows relative to the first recorded frame', () {
    final recorder = TestRecorder()..start('abc');

    recorder.add(_at(5000), _row);
    recorder.add(_at(5100), _row);

    expect(recorder.rowCount, 2);
    final lines = recorder.toCsv()!.trim().split('\n');
    expect(lines[1].split(',')[0], '0');
    expect(lines[2].split(',')[0], '100');
    expect(lines[1].split(',')[1], 'abc');
  });

  test('stop keeps the rows but takes no more', () {
    final recorder = TestRecorder()..start('abc');
    recorder.add(_at(0), _row);

    recorder.stop();
    recorder.add(_at(100), _row);

    expect(recorder.recording, isFalse);
    expect(recorder.rowCount, 1);
    expect(recorder.sessionId, 'abc');
  });

  test('stops by itself at the row cap', () {
    final recorder = TestRecorder(maxRows: 3)..start('abc');

    for (var i = 0; i < 5; i++) {
      recorder.add(_at(i * 100), _row);
    }

    expect(recorder.recording, isFalse);
    expect(recorder.rowCount, 3);
  });

  test(
    'a new start clears the old rows and times from the new first frame',
    () {
      final recorder = TestRecorder()..start('one');
      recorder.add(_at(0), _row);
      recorder.stop();

      recorder.start('two');
      expect(recorder.rowCount, 0);
      expect(recorder.sessionId, 'two');

      recorder.add(_at(9000), _row);
      expect(recorder.toCsv()!.split('\n')[1].split(',')[0], '0');
    },
  );

  test('toCsv is null with nothing recorded and starts with the header', () {
    final recorder = TestRecorder()..start('abc');
    expect(recorder.toCsv(), isNull);

    recorder.add(_at(0), _row);

    expect(recorder.toCsv(), startsWith(testCsvHeader));
  });
}
