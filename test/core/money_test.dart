import 'package:daftari/core/utils/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses Western and Arabic-Indic digits as integers', () {
    expect(Money.parse('123456789012345'), 123456789012345);
    expect(Money.parse('١٢٣٤٥٦٧٨٩٠١٢٣٤٥'), 123456789012345);
    expect(Money.parse('۱۲۳۴۵۶۷۸۹۰۱۲۳۴۵'), 123456789012345);
  });

  test('rejects empty, decimal, and non-numeric amounts', () {
    expect(Money.parse(''), isNull);
    expect(Money.parse('1.5'), isNull);
    expect(Money.parse('12x'), isNull);
  });

  test('formats large amounts with grouped digits and the SDG prefix', () {
    expect(Money.format(1000000), 'SDG 1,000,000');
    expect(Money.format(123456789012345), 'SDG 123,456,789,012,345');
  });
}
