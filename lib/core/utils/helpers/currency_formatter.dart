import 'package:intl/intl.dart';

/// Centralized currency formatting helper supporting Arabic & English locales.
abstract final class CurrencyFormatter {
  static String format(
    double amount, {
    required String currencyCode,
    required String localeCode,
    int decimalDigits = 2,
  }) {
    final normalizedLocale = localeCode == 'ar' ? 'ar_EG' : 'en_US';
    final effectiveDigits = amount % 1 == 0 ? 0 : decimalDigits;
    final symbol = _symbolFor(currencyCode, localeCode);
    final numberFormat = NumberFormat.decimalPatternDigits(
      locale: normalizedLocale,
      decimalDigits: effectiveDigits,
    );
    final formattedNumber = numberFormat.format(amount);
    return '$formattedNumber $symbol';
  }

  static String formatNumber(
    num value, {
    required String localeCode,
    int decimalDigits = 0,
  }) {
    final normalizedLocale = localeCode == 'ar' ? 'ar_EG' : 'en_US';
    return NumberFormat.decimalPatternDigits(
      locale: normalizedLocale,
      decimalDigits: decimalDigits,
    ).format(value);
  }

  static String _symbolFor(String currencyCode, String localeCode) {
    final isAr = localeCode == 'ar';
    return switch (currencyCode.toUpperCase()) {
      'EGP' => isAr ? 'ج.م' : 'EGP',
      'SAR' => isAr ? 'ر.س' : 'SAR',
      'AED' => isAr ? 'د.إ' : 'AED',
      'USD' => isAr ? 'دولار' : 'USD',
      _ => currencyCode,
    };
  }
}
