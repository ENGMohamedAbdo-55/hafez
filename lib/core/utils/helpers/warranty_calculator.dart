import '../constants/app_constants.dart';

enum WarrantyStatus {
  active,
  expiringSoon,
  expired,
}

/// Centralized date-only warranty status and remaining-days calculator.
abstract final class WarrantyCalculator {
  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  /// Calculates remaining calendar days from [referenceDate] (default today)
  /// to [endDate]. Negative means expired.
  static int remainingDays(DateTime endDate, {DateTime? referenceDate}) {
    final today = dateOnly(referenceDate ?? DateTime.now());
    final expiry = dateOnly(endDate);
    return expiry.difference(today).inDays;
  }

  /// Evaluates warranty status using date-only boundary rules:
  /// - Past expiration date (`remainingDays < 0`) -> [WarrantyStatus.expired]
  /// - 0 to 30 days remaining -> [WarrantyStatus.expiringSoon]
  /// - More than 30 days remaining -> [WarrantyStatus.active]
  static WarrantyStatus calculateStatus(
    DateTime endDate, {
    DateTime? referenceDate,
  }) {
    final days = remainingDays(endDate, referenceDate: referenceDate);
    if (days < 0) {
      return WarrantyStatus.expired;
    }
    if (days <= AppConstants.warrantyExpiringSoonDays) {
      return WarrantyStatus.expiringSoon;
    }
    return WarrantyStatus.active;
  }
}
