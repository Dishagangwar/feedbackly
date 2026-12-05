import 'package:feedbackly/core/csv_encoder.dart';
import 'package:feedbackly/core/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CsvEncoder', () {
    test('quotes cells and escapes quotes, commas and newlines', () {
      expect(
        CsvEncoder.encodeRow(['a,b', 'say "hi"', 'line1\nline2']),
        '"a,b","say ""hi""","line1\nline2"',
      );
    });

    test('neutralises spreadsheet formulas', () {
      for (final payload in ['=1+1', '+1', '-1', '@SUM(A1)', '\t=1']) {
        expect(CsvEncoder.encodeRow([payload]), '"\'$payload"');
      }
    });
  });

  group('Validators', () {
    test('email', () {
      expect(Validators.email('a@b.co'), isNull);
      expect(Validators.email('a@b'), isNotNull);
      expect(Validators.email('  '), isNotNull);
    });

    test('contact accepts separators and rejects letters', () {
      expect(Validators.contact('+91 98765-43210'), isNull);
      expect(Validators.contact('12345'), isNotNull);
      expect(Validators.contact('98765abcde'), isNotNull);
    });

    test('description has a minimum length', () {
      expect(Validators.description('too short'), isNotNull);
      expect(Validators.description('long enough text'), isNull);
    });
  });
}
