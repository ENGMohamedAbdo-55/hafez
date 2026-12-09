import 'package:equatable/equatable.dart';

enum AppThemePreference { system, light, dark }

/// Pure domain entity representing user preferences stored locally.
class AppSettingsEntity extends Equatable {
  const AppSettingsEntity({
    this.themePreference = AppThemePreference.system,
    this.localeCode = 'ar',
    this.currencyCode = 'EGP',
    this.notificationsEnabled = true,
    this.warrantyNotificationsEnabled = true,
    this.maintenanceNotificationsEnabled = true,
    this.reminderNotificationsEnabled = true,
    this.warrantyReminderDaysBefore = 14,
    this.pinEnabled = false,
    this.biometricEnabled = false,
    this.lockTimeoutSeconds = 0,
  });

  final AppThemePreference themePreference;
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

  AppSettingsEntity copyWith({
    AppThemePreference? themePreference,
    String? localeCode,
    String? currencyCode,
    bool? notificationsEnabled,
    bool? warrantyNotificationsEnabled,
    bool? maintenanceNotificationsEnabled,
    bool? reminderNotificationsEnabled,
    int? warrantyReminderDaysBefore,
    bool? pinEnabled,
    bool? biometricEnabled,
    int? lockTimeoutSeconds,
  }) {
    return AppSettingsEntity(
      themePreference: themePreference ?? this.themePreference,
      localeCode: localeCode ?? this.localeCode,
      currencyCode: currencyCode ?? this.currencyCode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      warrantyNotificationsEnabled:
          warrantyNotificationsEnabled ?? this.warrantyNotificationsEnabled,
      maintenanceNotificationsEnabled: maintenanceNotificationsEnabled ??
          this.maintenanceNotificationsEnabled,
      reminderNotificationsEnabled:
          reminderNotificationsEnabled ?? this.reminderNotificationsEnabled,
      warrantyReminderDaysBefore:
          warrantyReminderDaysBefore ?? this.warrantyReminderDaysBefore,
      pinEnabled: pinEnabled ?? this.pinEnabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      lockTimeoutSeconds: lockTimeoutSeconds ?? this.lockTimeoutSeconds,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        themePreference,
        localeCode,
        currencyCode,
        notificationsEnabled,
        warrantyNotificationsEnabled,
        maintenanceNotificationsEnabled,
        reminderNotificationsEnabled,
        warrantyReminderDaysBefore,
        pinEnabled,
        biometricEnabled,
        lockTimeoutSeconds,
      ];
}
