abstract final class MerchantNormalizer {
  static String normalize(String name) {
    return name
        .trim()
        .replaceAll(RegExp(r'[\u064b-\u065f\u0670\u06d6-\u06ed\u0640]'), '')
        .replaceAll(RegExp('[أإآ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAllMapped(RegExp(r'[\u0660-\u0669\u06f0-\u06f9]'), (match) {
          final digit = match.group(0)!.codeUnitAt(0);
          final westernDigit = digit >= 0x06f0
              ? digit - 0x06f0
              : digit - 0x0660;
          return String.fromCharCode(0x30 + westernDigit);
        })
        .replaceAll(RegExp(r'\s+'), ' ')
        .toLowerCase();
  }
}
