/// Pure Dart validation functions returning localization keys or null.
abstract final class AppValidators {
  static String? validateRequired(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return 'required:$fieldLabel';
    }
    return null;
  }

  static String? validateNonNegativeNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'validation.invalid_number';
    }
    final normalized = _normalizeDigits(value.trim());
    final parsed = double.tryParse(normalized);
    if (parsed == null) {
      return 'validation.invalid_number';
    }
    if (parsed < 0) {
      return 'validation.non_negative';
    }
    return null;
  }

  static double? parseLocalizedDouble(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final normalized = _normalizeDigits(value.trim());
    return double.tryParse(normalized);
  }

  static String? validateWarrantyDates({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    if (end.isBefore(start)) {
      return 'validation.end_before_start';
    }
    return null;
  }

  static String? validateReminderInput({
    required String title,
    required DateTime scheduledDate,
    bool requireFuture = false,
    DateTime? now,
  }) {
    if (title.trim().isEmpty) {
      return 'validation.required';
    }
    if (requireFuture) {
      final reference = now ?? DateTime.now();
      if (!scheduledDate.isAfter(reference)) {
        return 'validation.future_date_required';
      }
    }
    return null;
  }

  static String? validatePin(String? value) {
    if (value == null) return 'validation.invalid_pin';
    final digits = _normalizeDigits(value.trim());
    if (!RegExp(r'^\d{4,6}$').hasMatch(digits)) {
      return 'validation.invalid_pin';
    }
    return null;
  }

  static String _normalizeDigits(String input) {
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    const easternArabic = '۰۱۲۳۴۵۶۷۸۹';
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final char = String.fromCharCode(rune);
      final idx1 = arabicIndic.indexOf(char);
      if (idx1 != -1) {
        buffer.write(idx1);
        continue;
      }
      final idx2 = easternArabic.indexOf(char);
      if (idx2 != -1) {
        buffer.write(idx2);
        continue;
      }
      if (char == '٫' || char == ',') {
        buffer.write('.');
        continue;
      }
      buffer.write(char);
    }
    return buffer.toString();
  }
}
