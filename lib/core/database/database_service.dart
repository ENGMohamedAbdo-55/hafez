import 'package:hive_flutter/hive_flutter.dart';

import '../../../features/assets/data/models/asset_model.dart';
import '../../../features/assets/data/models/category_model.dart';
import '../../../features/documents/data/models/document_model.dart';
import '../../../features/maintenance/data/models/maintenance_model.dart';
import '../../../features/reminders/data/models/reminder_model.dart';
import '../../../features/settings/data/models/app_settings_model.dart';
import '../../../features/warranties/data/models/warranty_model.dart';
import '../utils/constants/app_constants.dart';
import '../utils/constants/hive_constants.dart';
import 'hive/default_category_seeder.dart';
import 'hive/hive_migration_manager.dart';
import 'hive/hive_registry.dart';

/// Exception thrown when database initialization or access fails.
class DatabaseException implements Exception {
  DatabaseException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => 'DatabaseException: $message ($cause)';
}

/// Centralized Hive database lifecycle manager and box provider.
class DatabaseService {
  bool _initialized = false;

  bool get isInitialized => _initialized;

  Box<AssetModel> get assetsBox => _requireBox<AssetModel>(HiveConstants.assetsBox);
  Box<CategoryModel> get categoriesBox =>
      _requireBox<CategoryModel>(HiveConstants.categoriesBox);
  Box<WarrantyModel> get warrantiesBox =>
      _requireBox<WarrantyModel>(HiveConstants.warrantiesBox);
  Box<MaintenanceModel> get maintenanceBox =>
      _requireBox<MaintenanceModel>(HiveConstants.maintenanceBox);
  Box<ReminderModel> get remindersBox =>
      _requireBox<ReminderModel>(HiveConstants.remindersBox);
  Box<DocumentModel> get documentsBox =>
      _requireBox<DocumentModel>(HiveConstants.documentsBox);
  Box<AppSettingsModel> get settingsBox =>
      _requireBox<AppSettingsModel>(HiveConstants.settingsBox);
  Box<dynamic> get metaBox => _requireBox<dynamic>(HiveConstants.metaBox);

  /// Initializes Hive, registers TypeAdapters, opens all boxes, runs
  /// migrations, and seeds initial defaults.
  ///
  /// Pass [testDirectoryPath] in tests to isolate Hive storage on disk.
  Future<void> init({String? testDirectoryPath}) async {
    if (_initialized) return;

    try {
      if (testDirectoryPath != null) {
        Hive.init(testDirectoryPath);
      } else {
        await Hive.initFlutter();
      }

      HiveRegistry.registerAdapters();

      await Future.wait<void>(<Future<void>>[
        Hive.openBox<AssetModel>(HiveConstants.assetsBox),
        Hive.openBox<CategoryModel>(HiveConstants.categoriesBox),
        Hive.openBox<WarrantyModel>(HiveConstants.warrantiesBox),
        Hive.openBox<MaintenanceModel>(HiveConstants.maintenanceBox),
        Hive.openBox<ReminderModel>(HiveConstants.remindersBox),
        Hive.openBox<DocumentModel>(HiveConstants.documentsBox),
        Hive.openBox<AppSettingsModel>(HiveConstants.settingsBox),
        Hive.openBox<dynamic>(HiveConstants.metaBox),
      ]);

      await HiveMigrationManager.migrateIfNeeded(
        Hive.box<dynamic>(HiveConstants.metaBox),
      );

      await DefaultCategorySeeder.seedIfNeeded(
        categoriesBox: Hive.box<CategoryModel>(HiveConstants.categoriesBox),
        metaBox: Hive.box<dynamic>(HiveConstants.metaBox),
      );

      await _ensureDefaultSettings();

      _initialized = true;
    } catch (e) {
      throw DatabaseException('Failed to initialize Hive database', e);
    }
  }

  Future<void> _ensureDefaultSettings() async {
    final box = Hive.box<AppSettingsModel>(HiveConstants.settingsBox);
    if (!box.containsKey(HiveConstants.settingsRecordKey)) {
      await box.put(
        HiveConstants.settingsRecordKey,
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
        ),
      );
    }
  }

  Box<T> _requireBox<T>(String boxName) {
    if (!_initialized || !Hive.isBoxOpen(boxName)) {
      throw DatabaseException(
        'DatabaseService must be initialized before accessing "$boxName".',
      );
    }
    return Hive.box<T>(boxName);
  }

  /// Clears user data boxes and re-seeds default categories while keeping
  /// schema metadata intact.
  Future<void> clearAllUserData() async {
    try {
      await Future.wait<void>(<Future<void>>[
        assetsBox.clear(),
        categoriesBox.clear(),
        warrantiesBox.clear(),
        maintenanceBox.clear(),
        remindersBox.clear(),
        documentsBox.clear(),
      ]);
      await metaBox.put(HiveConstants.defaultsSeededKey, false);
      await DefaultCategorySeeder.seedIfNeeded(
        categoriesBox: categoriesBox,
        metaBox: metaBox,
      );
    } catch (e) {
      throw DatabaseException('Failed to clear database user data', e);
    }
  }

  Future<void> close() async {
    if (!_initialized) return;
    await Hive.close();
    _initialized = false;
  }
}
