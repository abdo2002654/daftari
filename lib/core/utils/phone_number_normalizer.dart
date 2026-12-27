const defaultCountryCode = '249';

String? normalizePhoneNumber(
  String input, {
  String countryCode = defaultCountryCode,
}) {
  var digits = input
      .replaceAllMapped(
        RegExp(r'[٠-٩]'),
        (match) => '${match.group(0)!.codeUnitAt(0) - 0x0660}',
      )
      .replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.startsWith('00')) {
    digits = digits.substring(2);
  }
  if (digits.isEmpty) return null;
  if (digits.startsWith('0')) {
    digits = '$countryCode${digits.substring(1)}';
  }
  if (digits.length < 7 || digits.length > 15) return null;
  if (!digits.startsWith(countryCode) && digits.length < 7) return null;
  return digits;
}
