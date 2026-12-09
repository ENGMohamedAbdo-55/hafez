import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/notifications/notification_service.dart';
import '../../../../core/services/app_services.dart';
import '../../../../core/services/file_storage_service.dart';
import '../../domain/entities/app_settings_entity.dart';
import '../../domain/repositories/settings_repository.dart';
import 'settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({
    required this._settingsRepository,
    required this._appServices,
    required this._notificationService,
    required this._fileStorageService,
  }) : super(const SettingsState());

  final SettingsRepository _settingsRepository;
  final AppServices _appServices;
  final NotificationGateway _notificationService;
  final FileStorageService _fileStorageService;

  Future<void> loadSettings() async {
    emit(state.copyWith(status: SettingsStatus.loading, clearError: true));
    final result = await _settingsRepository.getSettings();
    final stats = await _fileStorageService.calculateStorageStats();

    result.fold(
      (failure) => emit(
        state.copyWith(
          status: SettingsStatus.error,
          errorMessage: failure.message,
          storageStats: stats,
        ),
      ),
      (settings) => emit(
        state.copyWith(
          status: SettingsStatus.loaded,
          settings: settings,
          storageStats: stats,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> refreshStorageStats() async {
    final stats = await _fileStorageService.calculateStorageStats();
    emit(state.copyWith(storageStats: stats));
  }

  Future<void> updateTheme(AppThemePreference preference) async {
    await _saveUpdated(state.settings.copyWith(themePreference: preference));
  }

  Future<void> updateLocale(String localeCode) async {
    await _saveUpdated(
      state.settings.copyWith(localeCode: localeCode),
      resyncNotifications: true,
    );
  }

  Future<void> updateCurrency(String currencyCode) async {
    await _saveUpdated(state.settings.copyWith(currencyCode: currencyCode));
  }

  Future<void> updateNotificationsEnabled(bool enabled) async {
    if (enabled) {
      await _notificationService.requestPermissions();
    }
    await _saveUpdated(
      state.settings.copyWith(notificationsEnabled: enabled),
      resyncNotifications: true,
    );
  }

  Future<void> updateWarrantyNotifications(bool enabled) async {
    await _saveUpdated(
      state.settings.copyWith(warrantyNotificationsEnabled: enabled),
      resyncNotifications: true,
    );
  }

  Future<void> updateMaintenanceNotifications(bool enabled) async {
    await _saveUpdated(
      state.settings.copyWith(maintenanceNotificationsEnabled: enabled),
      resyncNotifications: true,
    );
  }

  Future<void> updateReminderNotifications(bool enabled) async {
    await _saveUpdated(
      state.settings.copyWith(reminderNotificationsEnabled: enabled),
      resyncNotifications: true,
    );
  }

  Future<void> updateWarrantyDaysBefore(int days) async {
    await _saveUpdated(
      state.settings.copyWith(warrantyReminderDaysBefore: days),
      resyncNotifications: true,
    );
  }

  Future<void> updateSecurityPreferences({
    bool? pinEnabled,
    bool? biometricEnabled,
    int? lockTimeoutSeconds,
  }) async {
    await _saveUpdated(
      state.settings.copyWith(
        pinEnabled: pinEnabled,
        biometricEnabled: biometricEnabled,
        lockTimeoutSeconds: lockTimeoutSeconds,
      ),
    );
  }

  Future<bool> requestNotificationPermission() async {
    return _notificationService.requestPermissions();
  }

  Future<bool> clearAllData() async {
    try {
      await _appServices.clearAllApplicationData();
      await refreshStorageStats();
      return true;
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
      return false;
    }
  }

  Future<void> _saveUpdated(
    AppSettingsEntity updated, {
    bool resyncNotifications = false,
  }) async {
    final result = await _settingsRepository.saveSettings(updated);
    await result.fold(
      (failure) async => emit(
        state.copyWith(errorMessage: failure.message),
      ),
      (_) async {
        emit(state.copyWith(settings: updated, clearError: true));
        if (resyncNotifications) {
          await _appServices.reconcileNotifications();
        }
      },
    );
  }
}
