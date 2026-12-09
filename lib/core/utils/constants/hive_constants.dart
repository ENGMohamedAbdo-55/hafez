/// Stable Hive box names, TypeAdapter IDs, and schema versioning constants.
///
/// Never reuse or change existing typeIds once assigned.
abstract final class HiveConstants {
  // Hive Box Names
  static const String assetsBox = 'assetsBox';
  static const String categoriesBox = 'categoriesBox';
  static const String warrantiesBox = 'warrantiesBox';
  static const String maintenanceBox = 'maintenanceBox';
  static const String remindersBox = 'remindersBox';
  static const String documentsBox = 'documentsBox';
  static const String settingsBox = 'settingsBox';
  static const String metaBox = 'metaBox';

  // Unique and Stable TypeAdapter IDs
  static const int assetTypeId = 1;
  static const int categoryTypeId = 2;
  static const int warrantyTypeId = 3;
  static const int maintenanceTypeId = 4;
  static const int reminderTypeId = 5;
  static const int documentTypeId = 6;
  static const int settingsTypeId = 7;

  // Settings & Metadata Keys
  static const String settingsRecordKey = 'app_settings';
  static const String schemaVersionKey = 'schema_version';
  static const String defaultsSeededKey = 'defaults_seeded';

  // Current Schema Version
  static const int currentSchemaVersion = 1;
}
