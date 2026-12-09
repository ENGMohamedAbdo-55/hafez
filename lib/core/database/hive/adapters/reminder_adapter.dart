import 'package:hive/hive.dart';
import '../../../../features/reminders/data/models/reminder_model.dart';
import '../../../utils/constants/hive_constants.dart';

class ReminderModelAdapter extends TypeAdapter<ReminderModel> {
  @override
  final int typeId = HiveConstants.reminderTypeId;

  @override
  ReminderModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ReminderModel(
      id: fields[0] as String,
      assetId: fields[1] as String?,
      title: fields[2] as String,
      description: fields[3] as String,
      scheduledDate: fields[4] as DateTime,
      notificationId: fields[5] as int?,
      isCompleted: fields[6] as bool,
      isActive: fields[7] as bool,
      createdAt: fields[8] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, ReminderModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.assetId)
      ..writeByte(2)
      ..write(obj.title)
      ..writeByte(3)
      ..write(obj.description)
      ..writeByte(4)
      ..write(obj.scheduledDate)
      ..writeByte(5)
      ..write(obj.notificationId)
      ..writeByte(6)
      ..write(obj.isCompleted)
      ..writeByte(7)
      ..write(obj.isActive)
      ..writeByte(8)
      ..write(obj.createdAt);
  }
}
