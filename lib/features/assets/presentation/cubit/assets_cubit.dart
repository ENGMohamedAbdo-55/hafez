import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/services/app_services.dart';
import '../../../../core/utils/helpers/warranty_calculator.dart';
import '../../../warranties/domain/repositories/warranty_repository.dart';
import '../../domain/entities/asset_entity.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/repositories/asset_repository.dart';
import 'assets_state.dart';

class AssetsCubit extends Cubit<AssetsState> {
  AssetsCubit({
    required this._assetRepository,
    required this._warrantyRepository,
    required this._appServices,
    Uuid? uuid,
  })  : _uuid = uuid ?? const Uuid(),
        super(const AssetsState());

  final AssetRepository _assetRepository;
  final WarrantyRepository _warrantyRepository;
  final AppServices _appServices;
  final Uuid _uuid;

  Future<void> loadAssets() async {
    emit(state.copyWith(status: AssetsStatus.loading, clearError: true));

    final assetsResult = await _assetRepository.getAssets();
    final categoriesResult = await _assetRepository.getCategories();
    final warrantiesResult = await _warrantyRepository.getWarranties();

    final warrantyStatusMap = <String, WarrantyStatus>{};
    warrantiesResult.fold((_) {}, (warranties) {
      for (final w in warranties) {
        warrantyStatusMap[w.assetId] = w.status;
      }
    });

    final categories =
        categoriesResult.getOrElse(() => const <CategoryEntity>[]);

    assetsResult.fold(
      (failure) => emit(
        state.copyWith(
          status: AssetsStatus.error,
          errorMessage: failure.message,
          categories: categories,
        ),
      ),
      (assets) => emit(
        state.copyWith(
          status: AssetsStatus.loaded,
          assets: assets,
          categories: categories,
          warrantyStatusByAssetId: warrantyStatusMap,
          clearError: true,
        ),
      ),
    );
  }

  void setSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  void setCategoryFilter(String? categoryId) {
    if (categoryId == null) {
      emit(state.copyWith(clearCategory: true));
    } else {
      emit(state.copyWith(selectedCategoryId: categoryId));
    }
  }

  void setFilters({
    String? categoryId,
    bool clearCategory = false,
    String? condition,
    bool clearCondition = false,
    WarrantyStatus? warrantyStatus,
    bool clearWarrantyStatus = false,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    DateTime? purchaseStartDate,
    bool clearPurchaseStartDate = false,
    DateTime? purchaseEndDate,
    bool clearPurchaseEndDate = false,
  }) {
    emit(
      state.copyWith(
        selectedCategoryId: categoryId,
        clearCategory: clearCategory,
        selectedCondition: condition,
        clearCondition: clearCondition,
        selectedWarrantyStatus: warrantyStatus,
        clearWarrantyStatus: clearWarrantyStatus,
        minPrice: minPrice,
        clearMinPrice: clearMinPrice,
        maxPrice: maxPrice,
        clearMaxPrice: clearMaxPrice,
        purchaseStartDate: purchaseStartDate,
        clearPurchaseStartDate: clearPurchaseStartDate,
        purchaseEndDate: purchaseEndDate,
        clearPurchaseEndDate: clearPurchaseEndDate,
      ),
    );
  }

  void clearAllFilters() {
    emit(
      state.copyWith(
        searchQuery: '',
        clearCategory: true,
        clearCondition: true,
        clearWarrantyStatus: true,
        clearMinPrice: true,
        clearMaxPrice: true,
        clearPurchaseStartDate: true,
        clearPurchaseEndDate: true,
      ),
    );
  }

  void setSortOption(AssetSortOption sort) {
    emit(state.copyWith(sortOption: sort));
  }

  Future<bool> saveAsset({
    String? existingId,
    required String name,
    required String categoryId,
    String? brand,
    String? model,
    String? serialNumber,
    required double purchasePrice,
    required DateTime purchaseDate,
    required String condition,
    String? notes,
    String? imagePath,
    String? thumbnailPath,
    DateTime? existingCreatedAt,
  }) async {
    final now = DateTime.now();
    final asset = AssetEntity(
      id: existingId ?? _uuid.v4(),
      name: name.trim(),
      categoryId: categoryId,
      brand: _cleanOptional(brand),
      model: _cleanOptional(model),
      serialNumber: _cleanOptional(serialNumber),
      purchasePrice: purchasePrice,
      purchaseDate: purchaseDate,
      condition: condition,
      notes: _cleanOptional(notes),
      imagePath: imagePath,
      thumbnailPath: thumbnailPath,
      createdAt: existingCreatedAt ?? now,
      updatedAt: now,
    );

    final result = await _assetRepository.saveAsset(asset);
    return result.fold(
      (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return false;
      },
      (_) async {
        await loadAssets();
        return true;
      },
    );
  }

  Future<bool> deleteAsset(String assetId) async {
    try {
      await _appServices.deleteAssetSafely(assetId);
      await loadAssets();
      return true;
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
      return false;
    }
  }

  Future<bool> saveCategory({
    String? existingId,
    required String nameEn,
    required String nameAr,
    required int iconCodePoint,
    required int colorValue,
    bool isDefault = false,
    DateTime? existingCreatedAt,
  }) async {
    final cleanEn = nameEn.trim().isEmpty ? nameAr.trim() : nameEn.trim();
    final cleanAr = nameAr.trim().isEmpty ? nameEn.trim() : nameAr.trim();

    final category = CategoryEntity(
      id: existingId ?? _uuid.v4(),
      nameEn: cleanEn,
      nameAr: cleanAr,
      iconCodePoint: iconCodePoint,
      colorValue: colorValue,
      isDefault: isDefault,
      createdAt: existingCreatedAt ?? DateTime.now(),
    );

    final result = await _assetRepository.saveCategory(category);
    return result.fold(
      (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return false;
      },
      (_) async {
        await loadAssets();
        return true;
      },
    );
  }

  Future<String?> deleteCategory(String categoryId) async {
    final result = await _assetRepository.deleteCategory(categoryId);
    return result.fold(
      (failure) => failure.message,
      (_) async {
        if (state.selectedCategoryId == categoryId) {
          emit(state.copyWith(clearCategory: true));
        }
        await loadAssets();
        return null;
      },
    );
  }

  String? _cleanOptional(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
