import 'package:hive/hive.dart';
import '../../../../features/maintenance/data/models/maintenance_model.dart';
import '../../../utils/constants/hive_constants.dart';

class MaintenanceModelAdapter extends TypeAdapter<MaintenanceModel> {
  @override
  final int typeId = HiveConstants.maintenanceTypeId;

  @override
  MaintenanceModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return MaintenanceModel(
      id: fields[0] as String,
      assetId: fields[1] as String,
      title: fields[2] as String,
      description: fields[3] as String,
      cost: (fields[4] as num).toDouble(),
      maintenanceDate: fields[5] as DateTime,
      serviceCenter: fields[6] as String?,
      replacedParts: fields[7] as String?,
      nextMaintenanceDate: fields[8] as DateTime?,
      createdAt: fields[9] as DateTime,
      notificationId: fields[10] as int?,
    );
  }

  @override
  void write(BinaryWriter writer, MaintenanceModel obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.assetId)
      ..writeByte(2)
      ..write(obj.title)
      ..writeByte(3)
      ..write(obj.description)
      ..writeByte(4)
      ..write(obj.cost)
      ..writeByte(5)
      ..write(obj.maintenanceDate)
      ..writeByte(6)
      ..write(obj.serviceCenter)
      ..writeByte(7)
      ..write(obj.replacedParts)
      ..writeByte(8)
      ..write(obj.nextMaintenanceDate)
      ..writeByte(9)
      ..write(obj.createdAt)
      ..writeByte(10)
      ..write(obj.notificationId);
  }
}
