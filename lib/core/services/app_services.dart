import '../../features/assets/domain/repositories/asset_repository.dart';
import '../../features/documents/domain/repositories/document_repository.dart';
import '../../features/maintenance/domain/repositories/maintenance_repository.dart';
import '../../features/reminders/domain/repositories/reminder_repository.dart';
import '../../features/settings/domain/entities/app_settings_entity.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';
import '../../features/warranties/domain/repositories/warranty_repository.dart';
import '../database/database_service.dart';
import '../notifications/notification_service.dart';
import '../utils/helpers/date_formatter.dart';
import 'file_storage_service.dart';

/// Coordinates cross-feature business integrity rules and lifecycle workflows:
/// - Safe cascading asset deletion (records, notifications, local files)
/// - Reconciling local notifications against persisted Hive state
/// - Full local data reset
class AppServices {
  AppServices({
    required this._databaseService,
    required this._notificationService,
    required this._fileStorageService,
    required this._assetRepository,
    required this._warrantyRepository,
    required this._maintenanceRepository,
    required this._reminderRepository,
    required this._documentRepository,
    required this._settingsRepository,
  });

  final DatabaseService _databaseService;
  final NotificationGateway _notificationService;
  final FileStorageService _fileStorageService;
  final AssetRepository _assetRepository;
  final WarrantyRepository _warrantyRepository;
  final MaintenanceRepository _maintenanceRepository;
  final ReminderRepository _reminderRepository;
  final DocumentRepository _documentRepository;
  final SettingsRepository _settingsRepository;

  /// Deletes an asset and performs full cascading cleanup to prevent orphans:
  /// 1. Cancels and deletes linked warranty
  /// 2. Cancels and deletes linked maintenance records
  /// 3. Cancels and deletes linked reminders
  /// 4. Deletes linked documents and their local files
  /// 5. Deletes the asset image/thumbnail files
  /// 6. Deletes the asset record itself
  Future<void> deleteAssetSafely(String assetId) async {
    final assetResult = await _assetRepository.getAssetById(assetId);
    final asset = assetResult.fold((_) => null, (a) => a);

    // 1. Linked warranty
    final warrantyResult = await _warrantyRepository.getWarrantyByAssetId(assetId);
    final warranty = warrantyResult.fold((_) => null, (w) => w);
    if (warranty != null) {
      if (warranty.notificationId != null) {
        await _notificationService.cancel(warranty.notificationId!);
      }
      await _warrantyRepository.deleteWarranty(warranty.id);
    }

    // 2. Linked maintenance records
    final maintenanceResult =
        await _maintenanceRepository.getMaintenanceByAsset(assetId);
    final maintenanceList = maintenanceResult.fold((_) => const [], (m) => m);
    for (final record in maintenanceList) {
      if (record.notificationId != null) {
        await _notificationService.cancel(record.notificationId!);
      }
      await _maintenanceRepository.deleteMaintenance(record.id);
    }

    // 3. Linked reminders
    final remindersResult = await _reminderRepository.getReminders();
    final reminders = remindersResult.fold((_) => const [], (r) => r);
    for (final reminder in reminders.where((r) => r.assetId == assetId)) {
      if (reminder.notificationId != null) {
        await _notificationService.cancel(reminder.notificationId!);
      }
      await _reminderRepository.deleteReminder(reminder.id);
    }

    // 4. Linked documents and files
    final docsResult = await _documentRepository.getDocumentsByAsset(assetId);
    final docs = docsResult.fold((_) => const [], (d) => d);
    for (final doc in docs) {
      await _fileStorageService.deleteFileIfExists(doc.filePath);
      await _documentRepository.deleteDocument(doc.id);
    }

    // 5. Asset image files
    if (asset != null) {
      await _fileStorageService.deleteFileIfExists(asset.imagePath);
      await _fileStorageService.deleteFileIfExists(asset.thumbnailPath);
    }

    // 6. Asset record
    await _assetRepository.deleteAsset(assetId);
  }

  /// Synchronizes all scheduled local notifications with Hive records.
  ///
  /// Cancels stale pending notifications and reschedules active future
  /// reminders, warranty expiration alerts, and upcoming maintenance alerts.
  Future<void> reconcileNotifications() async {
    final settingsResult = await _settingsRepository.getSettings();
    final settings = settingsResult.fold(
      (_) => const AppSettingsEntity(),
      (s) => s,
    );

    await _notificationService.cancelAll();

    if (!settings.notificationsEnabled) {
      return;
    }

    final now = DateTime.now();
    final isAr = settings.localeCode == 'ar';

    final assetsResult = await _assetRepository.getAssets();
    final assetsMap = <String, String>{};
    assetsResult.fold(
      (_) {},
      (assets) {
        for (final asset in assets) {
          assetsMap[asset.id] = asset.name;
        }
      },
    );

    // 1. Custom Reminders
    if (settings.reminderNotificationsEnabled) {
      final remindersResult = await _reminderRepository.getReminders();
      final reminders = remindersResult.fold((_) => const [], (r) => r);
      for (final reminder in reminders) {
        if (reminder.isActive &&
            !reminder.isCompleted &&
            reminder.scheduledDate.isAfter(now)) {
          final notifId = reminder.notificationId ??
              NotificationService.stableIdFromKey('rem_${reminder.id}');
          final assetLabel = reminder.assetId != null
              ? assetsMap[reminder.assetId!]
              : null;
          final body = assetLabel != null && reminder.description.isEmpty
              ? assetLabel
              : reminder.description.isNotEmpty
                  ? reminder.description
                  : (assetLabel ?? reminder.title);

          await _notificationService.schedule(
            id: notifId,
            title: reminder.title,
            body: body,
            scheduledDate: reminder.scheduledDate,
            payload: reminder.assetId != null
                ? 'asset:${reminder.assetId}'
                : 'reminders',
          );
        }
      }
    }

    // 2. Warranty Expiration Notifications
    if (settings.warrantyNotificationsEnabled) {
      final warrantiesResult = await _warrantyRepository.getWarranties();
      final warranties = warrantiesResult.fold((_) => const [], (w) => w);
      for (final warranty in warranties) {
        final alertDay = warranty.endDate.subtract(
          Duration(days: settings.warrantyReminderDaysBefore),
        );
        final scheduled =
            DateTime(alertDay.year, alertDay.month, alertDay.day, 9, 0);
        if (scheduled.isAfter(now)) {
          final notifId = warranty.notificationId ??
              NotificationService.stableIdFromKey('war_${warranty.id}');
          final assetName = assetsMap[warranty.assetId] ??
              (isAr ? 'جهاز مسجل' : 'Registered Asset');
          final expiryText =
              DateFormatter.formatDate(warranty.endDate, settings.localeCode);
          final title =
              isAr ? 'تنبيه انتهاء الضمان' : 'Warranty Expiring Soon';
          final body = isAr
              ? 'ضمان $assetName ينتهي في $expiryText'
              : 'Warranty for $assetName expires on $expiryText';

          await _notificationService.schedule(
            id: notifId,
            title: title,
            body: body,
            scheduledDate: scheduled,
            payload: 'asset:${warranty.assetId}',
          );
        }
      }
    }

    // 3. Upcoming Maintenance Notifications
    if (settings.maintenanceNotificationsEnabled) {
      final maintenanceResult = await _maintenanceRepository.getMaintenanceList();
      final list = maintenanceResult.fold((_) => const [], (m) => m);
      for (final record in list) {
        final nextDate = record.nextMaintenanceDate;
        if (nextDate == null) continue;
        final scheduled =
            DateTime(nextDate.year, nextDate.month, nextDate.day, 9, 0);
        if (scheduled.isAfter(now)) {
          final notifId = record.notificationId ??
              NotificationService.stableIdFromKey('mnt_${record.id}');
          final assetName = assetsMap[record.assetId] ??
              (isAr ? 'جهاز مسجل' : 'Registered Asset');
          final title = isAr ? 'موعد صيانة قادم' : 'Upcoming Maintenance';
          final body = isAr
              ? 'صيانة مجدولة لـ $assetName: ${record.title}'
              : 'Scheduled maintenance for $assetName: ${record.title}';

          await _notificationService.schedule(
            id: notifId,
            title: title,
            body: body,
            scheduledDate: scheduled,
            payload: 'asset:${record.assetId}',
          );
        }
      }
    }
  }

  /// Clears all user data, media files, and scheduled notifications.
  Future<void> clearAllApplicationData() async {
    await _notificationService.cancelAll();
    await _fileStorageService.clearAllMedia();
    await _databaseService.clearAllUserData();
  }
}
