import 'dart:io';

import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/features/test_mode/domain/test_csv.dart';
import 'package:bangkyt/services/logger_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a CSV to the person running Test Mode. Throws [StorageFailure].
abstract interface class CsvExporter {
  Future<void> export({required String fileName, required String csv});
}

/// Writes the CSV to the temp directory and opens the system share sheet.
/// Used only when the tester taps Export; nothing is written otherwise.
class ShareCsvExporter implements CsvExporter {
  @override
  Future<void> export({required String fileName, required String csv}) async {
    try {
      final dir = await getTemporaryDirectory();
      await _deleteStaleExports(dir);

      final file = File('${dir.path}/$fileName');
      await file.writeAsString(csv);

      // Not deleted right away: the receiving app may still be reading it.
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          subject: fileName,
        ),
      );
    } on FileSystemException catch (error, stackTrace) {
      LoggerService.e('CSV export failed', error, stackTrace);
      throw const StorageFailure('CSV tidak dapat disimpan.');
    }
  }

  Future<void> _deleteStaleExports(Directory dir) async {
    await for (final entity in dir.list()) {
      final name = entity.uri.pathSegments.last;
      if (entity is File &&
          name.startsWith(testCsvFilePrefix) &&
          name.endsWith('.csv')) {
        await entity.delete();
      }
    }
  }
}
