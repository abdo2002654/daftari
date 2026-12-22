import 'package:intl/intl.dart';

abstract final class Money {
  static bool isPositive(int amount) => amount > 0;

  static int total(List<int> amounts) =>
      amounts.fold<int>(0, (sum, amount) => sum + amount);

  static int? parse(String value) {
    final normalized = normalizeDigits(value.trim());
    if (!RegExp(r'^[0-9]+$').hasMatch(normalized)) return null;
    return int.tryParse(normalized);
  }

  static String normalizeDigits(String value) {
    return value.replaceAllMapped(
      RegExp(r'[\u0660-\u0669\u06f0-\u06f9]'),
      (match) {
        final digit = match.group(0)!.codeUnitAt(0);
        final westernDigit = digit >= 0x06f0 ? digit - 0x06f0 : digit - 0x0660;
        return String.fromCharCode(0x30 + westernDigit);
      },
    );
  }

  static String format(int amount) =>
      'SDG ${NumberFormat.decimalPattern('en').format(amount)}';
}
