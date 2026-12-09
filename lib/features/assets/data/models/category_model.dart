import '../../domain/entities/category_entity.dart';

/// Hive-persisted data model for an asset category.
class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.iconCodePoint,
    required this.colorValue,
    required this.isDefault,
    required this.createdAt,
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final int iconCodePoint;
  final int colorValue;
  final bool isDefault;
  final DateTime createdAt;

  CategoryEntity toEntity() {
    return CategoryEntity(
      id: id,
      nameEn: nameEn,
      nameAr: nameAr,
      iconCodePoint: iconCodePoint,
      colorValue: colorValue,
      isDefault: isDefault,
      createdAt: createdAt,
    );
  }

  factory CategoryModel.fromEntity(CategoryEntity entity) {
    return CategoryModel(
      id: entity.id,
      nameEn: entity.nameEn,
      nameAr: entity.nameAr,
      iconCodePoint: entity.iconCodePoint,
      colorValue: entity.colorValue,
      isDefault: entity.isDefault,
      createdAt: entity.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'nameEn': nameEn,
      'nameAr': nameAr,
      'iconCodePoint': iconCodePoint,
      'colorValue': colorValue,
      'isDefault': isDefault,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'] as String,
      nameEn: json['nameEn'] as String,
      nameAr: json['nameAr'] as String,
      iconCodePoint: (json['iconCodePoint'] as num).toInt(),
      colorValue: (json['colorValue'] as num).toInt(),
      isDefault: json['isDefault'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
