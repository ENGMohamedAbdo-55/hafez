import 'package:hive/hive.dart';
import '../../../../features/settings/data/models/app_settings_model.dart';
import '../../../utils/constants/hive_constants.dart';

class AppSettingsModelAdapter extends TypeAdapter<AppSettingsModel> {
  @override
  final int typeId = HiveConstants.settingsTypeId;

  @override
  AppSettingsModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AppSettingsModel(
      themeMode: (fields[0] as String?) ?? 'system',
      localeCode: (fields[1] as String?) ?? 'ar',
      currencyCode: (fields[2] as String?) ?? 'EGP',
      notificationsEnabled: (fields[3] as bool?) ?? true,
      warrantyNotificationsEnabled: (fields[4] as bool?) ?? true,
      maintenanceNotificationsEnabled: (fields[5] as bool?) ?? true,
      reminderNotificationsEnabled: (fields[6] as bool?) ?? true,
      warrantyReminderDaysBefore: (fields[7] as int?) ?? 14,
      pinEnabled: (fields[8] as bool?) ?? false,
      biometricEnabled: (fields[9] as bool?) ?? false,
      lockTimeoutSeconds: (fields[10] as int?) ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, AppSettingsModel obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.themeMode)
      ..writeByte(1)
      ..write(obj.localeCode)
      ..writeByte(2)
      ..write(obj.currencyCode)
      ..writeByte(3)
      ..write(obj.notificationsEnabled)
      ..writeByte(4)
      ..write(obj.warrantyNotificationsEnabled)
      ..writeByte(5)
      ..write(obj.maintenanceNotificationsEnabled)
      ..writeByte(6)
      ..write(obj.reminderNotificationsEnabled)
      ..writeByte(7)
      ..write(obj.warrantyReminderDaysBefore)
      ..writeByte(8)
      ..write(obj.pinEnabled)
      ..writeByte(9)
      ..write(obj.biometricEnabled)
      ..writeByte(10)
      ..write(obj.lockTimeoutSeconds);
  }
}
