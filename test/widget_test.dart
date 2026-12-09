import 'package:flutter_test/flutter_test.dart';
import 'package:hafez/core/utils/helpers/currency_formatter.dart';

void main() {
  test('CurrencyFormatter formats EGP in Arabic and English locales', () {
    final en = CurrencyFormatter.format(
      1250,
      currencyCode: 'EGP',
      localeCode: 'en',
    );
    final ar = CurrencyFormatter.format(
      1250,
      currencyCode: 'EGP',
      localeCode: 'ar',
    );
    expect(en, contains('EGP'));
    expect(ar, contains('ج.م'));
  });
}
