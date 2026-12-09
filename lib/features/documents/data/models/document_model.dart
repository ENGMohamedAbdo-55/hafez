import '../../domain/entities/document_entity.dart';

/// Hive-persisted data model for a local document attachment.
class DocumentModel {
  const DocumentModel({
    required this.id,
    this.assetId,
    this.warrantyId,
    required this.name,
    required this.type,
    required this.filePath,
    required this.fileExtension,
    required this.addedAt,
    this.notes,
  });

  final String id;
  final String? assetId;
  final String? warrantyId;
  final String name;
  final String type;
  final String filePath;
  final String fileExtension;
  final DateTime addedAt;
  final String? notes;

  DocumentEntity toEntity() {
    return DocumentEntity(
      id: id,
      assetId: assetId,
      warrantyId: warrantyId,
      name: name,
      type: type,
      filePath: filePath,
      fileExtension: fileExtension,
      addedAt: addedAt,
      notes: notes,
    );
  }

  factory DocumentModel.fromEntity(DocumentEntity entity) {
    return DocumentModel(
      id: entity.id,
      assetId: entity.assetId,
      warrantyId: entity.warrantyId,
      name: entity.name,
      type: entity.type,
      filePath: entity.filePath,
      fileExtension: entity.fileExtension,
      addedAt: entity.addedAt,
      notes: entity.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'assetId': assetId,
      'warrantyId': warrantyId,
      'name': name,
      'type': type,
      'filePath': filePath,
      'fileExtension': fileExtension,
      'addedAt': addedAt.toIso8601String(),
      'notes': notes,
    };
  }

  factory DocumentModel.fromJson(Map<String, dynamic> json) {
    return DocumentModel(
      id: json['id'] as String,
      assetId: json['assetId'] as String?,
      warrantyId: json['warrantyId'] as String?,
      name: json['name'] as String,
      type: json['type'] as String,
      filePath: json['filePath'] as String,
      fileExtension: json['fileExtension'] as String,
      addedAt: DateTime.parse(json['addedAt'] as String),
      notes: json['notes'] as String?,
    );
  }
}
