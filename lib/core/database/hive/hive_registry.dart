import 'package:hive/hive.dart';

import 'adapters/app_settings_adapter.dart';
import 'adapters/asset_adapter.dart';
import 'adapters/category_adapter.dart';
import 'adapters/document_adapter.dart';
import 'adapters/maintenance_adapter.dart';
import 'adapters/reminder_adapter.dart';
import 'adapters/warranty_adapter.dart';
import '../../utils/constants/hive_constants.dart';

/// Registers all Hive TypeAdapters idempotently with stable typeIds.
abstract final class HiveRegistry {
  static void registerAdapters() {
    if (!Hive.isAdapterRegistered(HiveConstants.assetTypeId)) {
      Hive.registerAdapter(AssetModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveConstants.categoryTypeId)) {
      Hive.registerAdapter(CategoryModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveConstants.warrantyTypeId)) {
      Hive.registerAdapter(WarrantyModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveConstants.maintenanceTypeId)) {
      Hive.registerAdapter(MaintenanceModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveConstants.reminderTypeId)) {
      Hive.registerAdapter(ReminderModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveConstants.documentTypeId)) {
      Hive.registerAdapter(DocumentModelAdapter());
    }
    if (!Hive.isAdapterRegistered(HiveConstants.settingsTypeId)) {
      Hive.registerAdapter(AppSettingsModelAdapter());
    }
  }
}
