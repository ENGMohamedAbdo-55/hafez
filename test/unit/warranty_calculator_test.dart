import 'package:flutter_test/flutter_test.dart';
import 'package:hafez/core/utils/helpers/warranty_calculator.dart';

void main() {
  group('WarrantyCalculator', () {
    final ref = DateTime(2026, 6, 15, 22, 45);

    test('returns expired when endDate is strictly before today', () {
      final expiry = DateTime(2026, 6, 14, 23, 59);
      expect(
        WarrantyCalculator.calculateStatus(expiry, referenceDate: ref),
        WarrantyStatus.expired,
      );
      expect(
        WarrantyCalculator.remainingDays(expiry, referenceDate: ref),
        -1,
      );
    });

    test('returns expiringSoon when endDate is today (0 days left)', () {
      final expiry = DateTime(2026, 6, 15, 0, 1);
      expect(
        WarrantyCalculator.calculateStatus(expiry, referenceDate: ref),
        WarrantyStatus.expiringSoon,
      );
      expect(
        WarrantyCalculator.remainingDays(expiry, referenceDate: ref),
        0,
      );
    });

    test('returns expiringSoon when remaining days is exactly 30', () {
      final expiry = DateTime(2026, 7, 15, 8, 0);
      expect(
        WarrantyCalculator.remainingDays(expiry, referenceDate: ref),
        30,
      );
      expect(
        WarrantyCalculator.calculateStatus(expiry, referenceDate: ref),
        WarrantyStatus.expiringSoon,
      );
    });

    test('returns active when remaining days is 31 or more', () {
      final expiry = DateTime(2026, 7, 16, 0, 0);
      expect(
        WarrantyCalculator.remainingDays(expiry, referenceDate: ref),
        31,
      );
      expect(
        WarrantyCalculator.calculateStatus(expiry, referenceDate: ref),
        WarrantyStatus.active,
      );
    });
  });
}
