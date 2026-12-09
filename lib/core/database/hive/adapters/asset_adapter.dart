import 'package:hive/hive.dart';
import '../../../../features/assets/data/models/asset_model.dart';
import '../../../utils/constants/hive_constants.dart';

class AssetModelAdapter extends TypeAdapter<AssetModel> {
  @override
  final int typeId = HiveConstants.assetTypeId;

  @override
  AssetModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AssetModel(
      id: fields[0] as String,
      name: fields[1] as String,
      categoryId: fields[2] as String,
      brand: fields[3] as String?,
      model: fields[4] as String?,
      serialNumber: fields[5] as String?,
      purchasePrice: (fields[6] as num).toDouble(),
      purchaseDate: fields[7] as DateTime,
      condition: fields[8] as String,
      notes: fields[9] as String?,
      imagePath: fields[10] as String?,
      createdAt: fields[11] as DateTime,
      updatedAt: fields[12] as DateTime,
      thumbnailPath: fields[13] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, AssetModel obj) {
    writer
      ..writeByte(14)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.categoryId)
      ..writeByte(3)
      ..write(obj.brand)
      ..writeByte(4)
      ..write(obj.model)
      ..writeByte(5)
      ..write(obj.serialNumber)
      ..writeByte(6)
      ..write(obj.purchasePrice)
      ..writeByte(7)
      ..write(obj.purchaseDate)
      ..writeByte(8)
      ..write(obj.condition)
      ..writeByte(9)
      ..write(obj.notes)
      ..writeByte(10)
      ..write(obj.imagePath)
      ..writeByte(11)
      ..write(obj.createdAt)
      ..writeByte(12)
      ..write(obj.updatedAt)
      ..writeByte(13)
      ..write(obj.thumbnailPath);
  }
}
