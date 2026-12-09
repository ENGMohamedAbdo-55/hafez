import 'package:equatable/equatable.dart';

/// Pure domain entity representing a household asset or appliance.
class AssetEntity extends Equatable {
  const AssetEntity({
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

  AssetEntity copyWith({
    String? id,
    String? name,
    String? categoryId,
    String? brand,
    bool clearBrand = false,
    String? model,
    bool clearModel = false,
    String? serialNumber,
    bool clearSerialNumber = false,
    double? purchasePrice,
    DateTime? purchaseDate,
    String? condition,
    String? notes,
    bool clearNotes = false,
    String? imagePath,
    bool clearImagePath = false,
    String? thumbnailPath,
    bool clearThumbnailPath = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AssetEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      brand: clearBrand ? null : (brand ?? this.brand),
      model: clearModel ? null : (model ?? this.model),
      serialNumber:
          clearSerialNumber ? null : (serialNumber ?? this.serialNumber),
      purchasePrice: purchasePrice ?? this.purchasePrice,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      condition: condition ?? this.condition,
      notes: clearNotes ? null : (notes ?? this.notes),
      imagePath: clearImagePath ? null : (imagePath ?? this.imagePath),
      thumbnailPath:
          clearThumbnailPath ? null : (thumbnailPath ?? this.thumbnailPath),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        name,
        categoryId,
        brand,
        model,
        serialNumber,
        purchasePrice,
        purchaseDate,
        condition,
        notes,
        imagePath,
        thumbnailPath,
        createdAt,
        updatedAt,
      ];
}
