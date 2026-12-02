import 'package:bangkyt/features/test_mode/domain/test_csv.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'the export file name is the shared prefix, the session id and .csv',
    () {
      expect(testCsvFileName('abc'), '${testCsvFilePrefix}abc.csv');
      expect(testCsvFileName('abc'), endsWith('.csv'));
    },
  );

  test('the shared file name does not carry the app name', () {
    expect(testCsvFileName('abc').toLowerCase(), isNot(contains('bangkyt')));
  });

  test('the prefix is something the exporter can match to clean up', () {
    expect(testCsvFilePrefix, isNotEmpty);
    expect(testCsvFileName('x').startsWith(testCsvFilePrefix), isTrue);
  });
}
