abstract final class DateOnly {
  static DateTime today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  static DateTime fromStorage(String value) {
    final date = DateTime.parse(value);
    return DateTime(date.year, date.month, date.day);
  }

  static String toStorage(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static bool isFuture(DateTime value) {
    final date = DateTime(value.year, value.month, value.day);
    return date.isAfter(today());
  }
}
