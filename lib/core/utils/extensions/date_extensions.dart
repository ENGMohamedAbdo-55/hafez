extension DateExtensions on DateTime {
  DateTime get dateOnly => DateTime(year, month, day);

  bool isSameCalendarDay(DateTime other) =>
      year == other.year && month == other.month && day == other.day;
}
