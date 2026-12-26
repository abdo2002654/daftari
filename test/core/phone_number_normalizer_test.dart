import 'package:daftari/core/utils/phone_number_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes accepted Sudanese formats', () {
    expect(normalizePhoneNumber('0912345678'), '249912345678');
    expect(normalizePhoneNumber('+249912345678'), '249912345678');
    expect(normalizePhoneNumber('00249912345678'), '249912345678');
    expect(normalizePhoneNumber('٠٩١٢٣٤٥٦٧٨'), '249912345678');
  });

  test('rejects invalid phone numbers', () {
    expect(normalizePhoneNumber('123'), isNull);
    expect(normalizePhoneNumber(''), isNull);
  });
}
