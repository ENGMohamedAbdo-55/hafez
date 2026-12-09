import '../../domain/entities/app_settings_entity.dart';

/// Hive-persisted data model for application settings.
class AppSettingsModel {
  const AppSettingsModel({
    required this.themeMode,
    required this.localeCode,
    required this.currencyCode,
    required this.notificationsEnabled,
    required this.warrantyNotificationsEnabled,
    required this.maintenanceNotificationsEnabled,
    required this.reminderNotificationsEnabled,
    required this.warrantyReminderDaysBefore,
    required this.pinEnabled,
    required this.biometricEnabled,
    required this.lockTimeoutSeconds,
  });

  final String themeMode;
  final String localeCode;
  final String currencyCode;
  final bool notificationsEnabled;
  final bool warrantyNotificationsEnabled;
  final bool maintenanceNotificationsEnabled;
  final bool reminderNotificationsEnabled;
  final int warrantyReminderDaysBefore;
  final bool pinEnabled;
  final bool biometricEnabled;
  final int lockTimeoutSeconds;

  AppSettingsEntity toEntity() {
    return AppSettingsEntity(
      themePreference: _parseTheme(themeMode),
      localeCode: localeCode,
      currencyCode: currencyCode,
      notificationsEnabled: notificationsEnabled,
      warrantyNotificationsEnabled: warrantyNotificationsEnabled,
      maintenanceNotificationsEnabled: maintenanceNotificationsEnabled,
      reminderNotificationsEnabled: reminderNotificationsEnabled,
      warrantyReminderDaysBefore: warrantyReminderDaysBefore,
      pinEnabled: pinEnabled,
      biometricEnabled: biometricEnabled,
      lockTimeoutSeconds: lockTimeoutSeconds,
    );
  }

  factory AppSettingsModel.fromEntity(AppSettingsEntity entity) {
    return AppSettingsModel(
      themeMode: entity.themePreference.name,
      localeCode: entity.localeCode,
      currencyCode: entity.currencyCode,
      notificationsEnabled: entity.notificationsEnabled,
      warrantyNotificationsEnabled: entity.warrantyNotificationsEnabled,
      maintenanceNotificationsEnabled: entity.maintenanceNotificationsEnabled,
      reminderNotificationsEnabled: entity.reminderNotificationsEnabled,
      warrantyReminderDaysBefore: entity.warrantyReminderDaysBefore,
      pinEnabled: entity.pinEnabled,
      biometricEnabled: entity.biometricEnabled,
      lockTimeoutSeconds: entity.lockTimeoutSeconds,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'themeMode': themeMode,
      'localeCode': localeCode,
      'currencyCode': currencyCode,
      'notificationsEnabled': notificationsEnabled,
      'warrantyNotificationsEnabled': warrantyNotificationsEnabled,
      'maintenanceNotificationsEnabled': maintenanceNotificationsEnabled,
      'reminderNotificationsEnabled': reminderNotificationsEnabled,
      'warrantyReminderDaysBefore': warrantyReminderDaysBefore,
      'pinEnabled': pinEnabled,
      'biometricEnabled': biometricEnabled,
      'lockTimeoutSeconds': lockTimeoutSeconds,
    };
  }

  factory AppSettingsModel.fromJson(Map<String, dynamic> json) {
    return AppSettingsModel(
      themeMode: (json['themeMode'] as String?) ?? 'system',
      localeCode: (json['localeCode'] as String?) ?? 'ar',
      currencyCode: (json['currencyCode'] as String?) ?? 'EGP',
      notificationsEnabled: (json['notificationsEnabled'] as bool?) ?? true,
      warrantyNotificationsEnabled:
          (json['warrantyNotificationsEnabled'] as bool?) ?? true,
      maintenanceNotificationsEnabled:
          (json['maintenanceNotificationsEnabled'] as bool?) ?? true,
      reminderNotificationsEnabled:
          (json['reminderNotificationsEnabled'] as bool?) ?? true,
      warrantyReminderDaysBefore:
          (json['warrantyReminderDaysBefore'] as num?)?.toInt() ?? 14,
      pinEnabled: (json['pinEnabled'] as bool?) ?? false,
      biometricEnabled: (json['biometricEnabled'] as bool?) ?? false,
      lockTimeoutSeconds:
          (json['lockTimeoutSeconds'] as num?)?.toInt() ?? 0,
    );
  }

  static AppThemePreference _parseTheme(String raw) {
    return switch (raw) {
      'light' => AppThemePreference.light,
      'dark' => AppThemePreference.dark,
      _ => AppThemePreference.system,
    };
  }
}
