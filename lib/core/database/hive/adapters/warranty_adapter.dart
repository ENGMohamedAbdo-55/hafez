import 'package:hive/hive.dart';
import '../../../../features/warranties/data/models/warranty_model.dart';
import '../../../utils/constants/hive_constants.dart';

class WarrantyModelAdapter extends TypeAdapter<WarrantyModel> {
  @override
  final int typeId = HiveConstants.warrantyTypeId;

  @override
  WarrantyModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return WarrantyModel(
      id: fields[0] as String,
      assetId: fields[1] as String,
      startDate: fields[2] as DateTime,
      endDate: fields[3] as DateTime,
      provider: fields[4] as String?,
      invoiceNumber: fields[5] as String?,
      notes: fields[6] as String?,
      createdAt: fields[7] as DateTime,
      updatedAt: fields[8] as DateTime,
      notificationId: fields[9] as int?,
    );
  }

  @override
  void write(BinaryWriter writer, WarrantyModel obj) {
    writer
      ..writeByte(10)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.assetId)
      ..writeByte(2)
      ..write(obj.startDate)
      ..writeByte(3)
      ..write(obj.endDate)
      ..writeByte(4)
      ..write(obj.provider)
      ..writeByte(5)
      ..write(obj.invoiceNumber)
      ..writeByte(6)
      ..write(obj.notes)
      ..writeByte(7)
      ..write(obj.createdAt)
      ..writeByte(8)
      ..write(obj.updatedAt)
      ..writeByte(9)
      ..write(obj.notificationId);
  }
}
