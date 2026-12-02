import 'package:bangkyt/features/test_mode/domain/test_csv.dart';
import 'package:bangkyt/features/test_mode/domain/test_frame_record.dart';

/// In-memory recording shared by the pose and hand Test Modes: one row per
/// frame, nothing written anywhere until the tester exports. Rows hold
/// measured values only (no landmark coordinates, no images).
class TestRecorder {
  /// [maxRows] bounds memory: recording stops by itself there (about 33
  /// minutes at 30 fps).
  TestRecorder({this.maxRows = 60000});

  final int maxRows;

  bool _recording = false;
  String? _sessionId;
  DateTime? _firstFrame;
  final List<TestFrameRecord> _rows = [];

  bool get recording => _recording;

  /// Id of the latest recording; null before the first one.
  String? get sessionId => _sessionId;
  int get rowCount => _rows.length;

  /// Begins a new recording under [sessionId], dropping the previous rows.
  void start(String sessionId) {
    _sessionId = sessionId;
    _firstFrame = null;
    _rows.clear();
    _recording = true;
  }

  void stop() => _recording = false;

  /// Adds one row for the frame taken at [frameTime] while recording.
  /// [build] gets the session id and the milliseconds since the first
  /// recorded frame.
  void add(
    DateTime frameTime,
    TestFrameRecord Function(String sessionId, int timestampMs) build,
  ) {
    if (!_recording) return;
    final first = _firstFrame ??= frameTime;
    _rows.add(build(_sessionId!, frameTime.difference(first).inMilliseconds));
    if (_rows.length >= maxRows) _recording = false;
  }

  /// The CSV text, or null when nothing was recorded.
  String? toCsv() => _rows.isEmpty ? null : buildTestCsv(_rows);
}
