/// Domain and application-wide constants.
abstract final class AppConstants {
  static const String appNameEn = 'Hafez';
  static const String appNameAr = 'حافظ';

  static const String defaultLocaleCode = 'ar';
  static const String defaultCurrencyCode = 'EGP';
  static const int warrantyExpiringSoonDays = 30;
  static const int defaultWarrantyAlertDays = 14;

  static const int backupFormatVersion = 1;
  static const String backupFileExtension = 'hafezbackup';
  static const String qrPrefix = 'hafez://asset/';

  static const List<String> supportedCurrencies = <String>[
    'EGP',
    'SAR',
    'AED',
    'USD',
  ];

  static const List<String> assetConditions = <String>[
    'new',
    'excellent',
    'good',
    'fair',
    'poor',
  ];

  static const List<String> documentTypes = <String>[
    'purchase_invoice',
    'warranty_certificate',
    'maintenance_invoice',
    'user_manual',
    'other',
  ];

  static const List<String> supportedImageExtensions = <String>[
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  static const List<String> supportedDocumentExtensions = <String>[
    'pdf',
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];
}
