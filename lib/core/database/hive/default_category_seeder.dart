import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../../../features/assets/data/models/category_model.dart';
import '../../utils/constants/app_colors.dart';
import '../../utils/constants/hive_constants.dart';

/// Seeds the five protected default asset categories on first launch or reset.
abstract final class DefaultCategorySeeder {
  static const String homeAppliancesId = 'cat_home_appliances';
  static const String electronicsId = 'cat_electronics';
  static const String furnitureId = 'cat_furniture';
  static const String kitchenAppliancesId = 'cat_kitchen_appliances';
  static const String otherId = 'cat_other';

  static Future<void> seedIfNeeded({
    required Box<CategoryModel> categoriesBox,
    required Box<dynamic> metaBox,
  }) async {
    final alreadySeeded =
        metaBox.get(HiveConstants.defaultsSeededKey) as bool? ?? false;
    if (alreadySeeded && categoriesBox.isNotEmpty) {
      return;
    }

    final now = DateTime.now();
    final defaults = <CategoryModel>[
      CategoryModel(
        id: homeAppliancesId,
        nameEn: 'Home Appliances',
        nameAr: 'الأجهزة المنزلية',
        iconCodePoint: Icons.local_laundry_service_rounded.codePoint,
        colorValue: AppColors.categoryPalette[0].toARGB32(),
        isDefault: true,
        createdAt: now,
      ),
      CategoryModel(
        id: electronicsId,
        nameEn: 'Electronics',
        nameAr: 'الإلكترونيات',
        iconCodePoint: Icons.devices_rounded.codePoint,
        colorValue: AppColors.categoryPalette[1].toARGB32(),
        isDefault: true,
        createdAt: now,
      ),
      CategoryModel(
        id: furnitureId,
        nameEn: 'Furniture',
        nameAr: 'الأثاث',
        iconCodePoint: Icons.chair_rounded.codePoint,
        colorValue: AppColors.categoryPalette[2].toARGB32(),
        isDefault: true,
        createdAt: now,
      ),
      CategoryModel(
        id: kitchenAppliancesId,
        nameEn: 'Kitchen Appliances',
        nameAr: 'أجهزة المطبخ',
        iconCodePoint: Icons.kitchen_rounded.codePoint,
        colorValue: AppColors.categoryPalette[5].toARGB32(),
        isDefault: true,
        createdAt: now,
      ),
      CategoryModel(
        id: otherId,
        nameEn: 'Other',
        nameAr: 'أخرى',
        iconCodePoint: Icons.category_rounded.codePoint,
        colorValue: AppColors.categoryPalette[7].toARGB32(),
        isDefault: true,
        createdAt: now,
      ),
    ];

    for (final category in defaults) {
      if (!categoriesBox.containsKey(category.id)) {
        await categoriesBox.put(category.id, category);
      }
    }
    await metaBox.put(HiveConstants.defaultsSeededKey, true);
  }
}
