import 'package:hive/hive.dart';
import '../../../../features/documents/data/models/document_model.dart';
import '../../../utils/constants/hive_constants.dart';

class DocumentModelAdapter extends TypeAdapter<DocumentModel> {
  @override
  final int typeId = HiveConstants.documentTypeId;

  @override
  DocumentModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return DocumentModel(
      id: fields[0] as String,
      assetId: fields[1] as String?,
      name: fields[2] as String,
      type: fields[3] as String,
      filePath: fields[4] as String,
      fileExtension: fields[5] as String,
      addedAt: fields[6] as DateTime,
      notes: fields[7] as String?,
      warrantyId: fields[8] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, DocumentModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.assetId)
      ..writeByte(2)
      ..write(obj.name)
      ..writeByte(3)
      ..write(obj.type)
      ..writeByte(4)
      ..write(obj.filePath)
      ..writeByte(5)
      ..write(obj.fileExtension)
      ..writeByte(6)
      ..write(obj.addedAt)
      ..writeByte(7)
      ..write(obj.notes)
      ..writeByte(8)
      ..write(obj.warrantyId);
  }
}
