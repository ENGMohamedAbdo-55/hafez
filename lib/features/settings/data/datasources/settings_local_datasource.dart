import '../../../../core/database/database_service.dart';
import '../../../../core/utils/constants/app_constants.dart';
import '../../../../core/utils/constants/hive_constants.dart';
import '../models/app_settings_model.dart';

class SettingsLocalDataSource {
  SettingsLocalDataSource(this._databaseService);

  final DatabaseService _databaseService;

  AppSettingsModel getSettings() {
    return _databaseService.settingsBox.get(HiveConstants.settingsRecordKey) ??
        const AppSettingsModel(
          themeMode: 'system',
          localeCode: AppConstants.defaultLocaleCode,
          currencyCode: AppConstants.defaultCurrencyCode,
          notificationsEnabled: true,
          warrantyNotificationsEnabled: true,
          maintenanceNotificationsEnabled: true,
          reminderNotificationsEnabled: true,
          warrantyReminderDaysBefore: AppConstants.defaultWarrantyAlertDays,
          pinEnabled: false,
          biometricEnabled: false,
          lockTimeoutSeconds: 0,
        );
  }

  Future<void> saveSettings(AppSettingsModel model) async {
    await _databaseService.settingsBox
        .put(HiveConstants.settingsRecordKey, model);
  }
}
