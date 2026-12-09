import 'package:equatable/equatable.dart';

/// Pure domain entity representing an asset category.
class CategoryEntity extends Equatable {
  const CategoryEntity({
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

  String localizedName(String localeCode) =>
      localeCode == 'ar' ? nameAr : nameEn;

  CategoryEntity copyWith({
    String? id,
    String? nameEn,
    String? nameAr,
    int? iconCodePoint,
    int? colorValue,
    bool? isDefault,
    DateTime? createdAt,
  }) {
    return CategoryEntity(
      id: id ?? this.id,
      nameEn: nameEn ?? this.nameEn,
      nameAr: nameAr ?? this.nameAr,
      iconCodePoint: iconCodePoint ?? this.iconCodePoint,
      colorValue: colorValue ?? this.colorValue,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        nameEn,
        nameAr,
        iconCodePoint,
        colorValue,
        isDefault,
        createdAt,
      ];
}
