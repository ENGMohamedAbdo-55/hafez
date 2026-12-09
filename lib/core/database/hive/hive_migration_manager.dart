import 'package:hive/hive.dart';
import '../../utils/constants/hive_constants.dart';

/// Handles forward schema versioning and migrations across Hive boxes.
abstract final class HiveMigrationManager {
  static Future<void> migrateIfNeeded(Box<dynamic> metaBox) async {
    final storedVersion =
        metaBox.get(HiveConstants.schemaVersionKey) as int? ?? 0;

    if (storedVersion >= HiveConstants.currentSchemaVersion) {
      return;
    }

    // Sequential migration steps for future schema updates.
    if (storedVersion < 1) {
      // Initial v1 schema baseline.
      await metaBox.put(
        HiveConstants.schemaVersionKey,
        HiveConstants.currentSchemaVersion,
      );
    }
  }
}
