import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/services/csv_exporter.dart';

/// Remembers what it was asked to export instead of opening a share sheet.
class FakeCsvExporter implements CsvExporter {
  FakeCsvExporter({this.failure});

  final Failure? failure;
  String? fileName;
  String? csv;

  @override
  Future<void> export({required String fileName, required String csv}) async {
    if (failure != null) throw failure!;
    this.fileName = fileName;
    this.csv = csv;
  }
}
