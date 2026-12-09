import 'package:intl/intl.dart';

/// Centralized date and time formatting helper respecting active locale.
abstract final class DateFormatter {
  static String formatDate(DateTime date, String localeCode) {
    final normalizedLocale = localeCode == 'ar' ? 'ar' : 'en';
    return DateFormat.yMMMd(normalizedLocale).format(date);
  }

  static String formatShortDate(DateTime date, String localeCode) {
    final normalizedLocale = localeCode == 'ar' ? 'ar' : 'en';
    return DateFormat.yMd(normalizedLocale).format(date);
  }

  static String formatDateTime(DateTime dateTime, String localeCode) {
    final normalizedLocale = localeCode == 'ar' ? 'ar' : 'en';
    return '${DateFormat.yMMMd(normalizedLocale).format(dateTime)} • '
        '${DateFormat.jm(normalizedLocale).format(dateTime)}';
  }

  static String formatMonthYear(DateTime date, String localeCode) {
    final normalizedLocale = localeCode == 'ar' ? 'ar' : 'en';
    return DateFormat.yMMM(normalizedLocale).format(date);
  }
}
