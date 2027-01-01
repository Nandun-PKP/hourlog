import 'package:intl/intl.dart';

class AppDateUtils {
  static String toDateKey(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  static String toMonthKey(DateTime date) {
    return DateFormat('yyyy-MM').format(date);
  }

  static DateTime fromDateKey(String dateKey) {
    return DateFormat('yyyy-MM-dd').parse(dateKey);
  }

  static String formatHour(int hour) {
    final h = hour.toString().padLeft(2, '0');
    return '$h:00';
  }

  static String formatHourRange(int hour) {
    final start = hour.toString().padLeft(2, '0');
    final end = ((hour + 1) % 24).toString().padLeft(2, '0');
    return '$start:00 - $end:00';
  }

  static String formatDisplayDate(DateTime date) {
    return DateFormat('EEE, MMM d, yyyy').format(date);
  }
}
