import '../../domain/entities/asset_entity.dart';

/// Hive-persisted data model for an asset. Separate from [AssetEntity].
class AssetModel {
  const AssetModel({
    required this.id,
    required this.name,
    required this.categoryId,
    this.brand,
    this.model,
    this.serialNumber,
    required this.purchasePrice,
    required this.purchaseDate,
    required this.condition,
    this.notes,
    this.imagePath,
    this.thumbnailPath,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String categoryId;
  final String? brand;
  final String? model;
  final String? serialNumber;
  final double purchasePrice;
  final DateTime purchaseDate;
  final String condition;
  final String? notes;
  final String? imagePath;
  final String? thumbnailPath;
  final DateTime createdAt;
  final DateTime updatedAt;

  AssetEntity toEntity() {
    return AssetEntity(
      id: id,
      name: name,
      categoryId: categoryId,
      brand: brand,
      model: model,
      serialNumber: serialNumber,
      purchasePrice: purchasePrice,
      purchaseDate: purchaseDate,
      condition: condition,
      notes: notes,
      imagePath: imagePath,
      thumbnailPath: thumbnailPath,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory AssetModel.fromEntity(AssetEntity entity) {
    return AssetModel(
      id: entity.id,
      name: entity.name,
      categoryId: entity.categoryId,
      brand: entity.brand,
      model: entity.model,
      serialNumber: entity.serialNumber,
      purchasePrice: entity.purchasePrice,
      purchaseDate: entity.purchaseDate,
      condition: entity.condition,
      notes: entity.notes,
      imagePath: entity.imagePath,
      thumbnailPath: entity.thumbnailPath,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'categoryId': categoryId,
      'brand': brand,
      'model': model,
      'serialNumber': serialNumber,
      'purchasePrice': purchasePrice,
      'purchaseDate': purchaseDate.toIso8601String(),
      'condition': condition,
      'notes': notes,
      'imagePath': imagePath,
      'thumbnailPath': thumbnailPath,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory AssetModel.fromJson(Map<String, dynamic> json) {
    return AssetModel(
      id: json['id'] as String,
      name: json['name'] as String,
      categoryId: json['categoryId'] as String,
      brand: json['brand'] as String?,
      model: json['model'] as String?,
      serialNumber: json['serialNumber'] as String?,
      purchasePrice: (json['purchasePrice'] as num).toDouble(),
      purchaseDate: DateTime.parse(json['purchaseDate'] as String),
      condition: json['condition'] as String,
      notes: json['notes'] as String?,
      imagePath: json['imagePath'] as String?,
      thumbnailPath: json['thumbnailPath'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
