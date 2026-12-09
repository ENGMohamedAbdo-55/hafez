import 'package:equatable/equatable.dart';

/// Pure domain entity representing an attached local document (PDF or image).
class DocumentEntity extends Equatable {
  const DocumentEntity({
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

  bool get isPdf => fileExtension.toLowerCase() == 'pdf';

  DocumentEntity copyWith({
    String? id,
    String? assetId,
    bool clearAssetId = false,
    String? warrantyId,
    bool clearWarrantyId = false,
    String? name,
    String? type,
    String? filePath,
    String? fileExtension,
    DateTime? addedAt,
    String? notes,
    bool clearNotes = false,
  }) {
    return DocumentEntity(
      id: id ?? this.id,
      assetId: clearAssetId ? null : (assetId ?? this.assetId),
      warrantyId: clearWarrantyId ? null : (warrantyId ?? this.warrantyId),
      name: name ?? this.name,
      type: type ?? this.type,
      filePath: filePath ?? this.filePath,
      fileExtension: fileExtension ?? this.fileExtension,
      addedAt: addedAt ?? this.addedAt,
      notes: clearNotes ? null : (notes ?? this.notes),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        assetId,
        warrantyId,
        name,
        type,
        filePath,
        fileExtension,
        addedAt,
        notes,
      ];
}
