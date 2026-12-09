import 'package:equatable/equatable.dart';
import '../../../../core/utils/helpers/warranty_calculator.dart';
import '../../domain/entities/asset_entity.dart';
import '../../domain/entities/category_entity.dart';

enum AssetsStatus { initial, loading, loaded, error }

enum AssetSortOption { newest, oldest, name, priceHigh, priceLow }

class AssetsState extends Equatable {
  const AssetsState({
    this.status = AssetsStatus.initial,
    this.assets = const <AssetEntity>[],
    this.categories = const <CategoryEntity>[],
    this.warrantyStatusByAssetId = const <String, WarrantyStatus>{},
    this.searchQuery = '',
    this.selectedCategoryId,
    this.selectedCondition,
    this.selectedWarrantyStatus,
    this.minPrice,
    this.maxPrice,
    this.purchaseStartDate,
    this.purchaseEndDate,
    this.sortOption = AssetSortOption.newest,
    this.errorMessage,
  });

  final AssetsStatus status;
  final List<AssetEntity> assets;
  final List<CategoryEntity> categories;
  final Map<String, WarrantyStatus> warrantyStatusByAssetId;
  final String searchQuery;
  final String? selectedCategoryId;
  final String? selectedCondition;
  final WarrantyStatus? selectedWarrantyStatus;
  final double? minPrice;
  final double? maxPrice;
  final DateTime? purchaseStartDate;
  final DateTime? purchaseEndDate;
  final AssetSortOption sortOption;
  final String? errorMessage;

  Map<String, CategoryEntity> get categoriesById => <String, CategoryEntity>{
        for (final c in categories) c.id: c,
      };

  bool get hasActiveFilters =>
      selectedCategoryId != null ||
      selectedCondition != null ||
      selectedWarrantyStatus != null ||
      minPrice != null ||
      maxPrice != null ||
      purchaseStartDate != null ||
      purchaseEndDate != null;

  List<AssetEntity> get filteredAssets {
    final query = searchQuery.trim().toLowerCase();
    final filtered = assets.where((asset) {
      if (query.isNotEmpty) {
        final matchesName = asset.name.toLowerCase().contains(query);
        final matchesBrand =
            asset.brand?.toLowerCase().contains(query) ?? false;
        final matchesModel =
            asset.model?.toLowerCase().contains(query) ?? false;
        final matchesSerial =
            asset.serialNumber?.toLowerCase().contains(query) ?? false;
        if (!matchesName && !matchesBrand && !matchesModel && !matchesSerial) {
          return false;
        }
      }
      if (selectedCategoryId != null &&
          asset.categoryId != selectedCategoryId) {
        return false;
      }
      if (selectedCondition != null && asset.condition != selectedCondition) {
        return false;
      }
      if (selectedWarrantyStatus != null &&
          warrantyStatusByAssetId[asset.id] != selectedWarrantyStatus) {
        return false;
      }
      if (minPrice != null && asset.purchasePrice < minPrice!) {
        return false;
      }
      if (maxPrice != null && asset.purchasePrice > maxPrice!) {
        return false;
      }
      if (purchaseStartDate != null) {
        final start = DateTime(
          purchaseStartDate!.year,
          purchaseStartDate!.month,
          purchaseStartDate!.day,
        );
        final d = DateTime(
          asset.purchaseDate.year,
          asset.purchaseDate.month,
          asset.purchaseDate.day,
        );
        if (d.isBefore(start)) return false;
      }
      if (purchaseEndDate != null) {
        final end = DateTime(
          purchaseEndDate!.year,
          purchaseEndDate!.month,
          purchaseEndDate!.day,
        );
        final d = DateTime(
          asset.purchaseDate.year,
          asset.purchaseDate.month,
          asset.purchaseDate.day,
        );
        if (d.isAfter(end)) return false;
      }
      return true;
    }).toList();

    switch (sortOption) {
      case AssetSortOption.newest:
        filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case AssetSortOption.oldest:
        filtered.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      case AssetSortOption.name:
        filtered.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case AssetSortOption.priceHigh:
        filtered.sort((a, b) => b.purchasePrice.compareTo(a.purchasePrice));
      case AssetSortOption.priceLow:
        filtered.sort((a, b) => a.purchasePrice.compareTo(b.purchasePrice));
    }

    return filtered;
  }

  AssetsState copyWith({
    AssetsStatus? status,
    List<AssetEntity>? assets,
    List<CategoryEntity>? categories,
    Map<String, WarrantyStatus>? warrantyStatusByAssetId,
    String? searchQuery,
    String? selectedCategoryId,
    bool clearCategory = false,
    String? selectedCondition,
    bool clearCondition = false,
    WarrantyStatus? selectedWarrantyStatus,
    bool clearWarrantyStatus = false,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    DateTime? purchaseStartDate,
    bool clearPurchaseStartDate = false,
    DateTime? purchaseEndDate,
    bool clearPurchaseEndDate = false,
    AssetSortOption? sortOption,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AssetsState(
      status: status ?? this.status,
      assets: assets ?? this.assets,
      categories: categories ?? this.categories,
      warrantyStatusByAssetId:
          warrantyStatusByAssetId ?? this.warrantyStatusByAssetId,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedCategoryId: clearCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      selectedCondition:
          clearCondition ? null : (selectedCondition ?? this.selectedCondition),
      selectedWarrantyStatus: clearWarrantyStatus
          ? null
          : (selectedWarrantyStatus ?? this.selectedWarrantyStatus),
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      purchaseStartDate: clearPurchaseStartDate
          ? null
          : (purchaseStartDate ?? this.purchaseStartDate),
      purchaseEndDate: clearPurchaseEndDate
          ? null
          : (purchaseEndDate ?? this.purchaseEndDate),
      sortOption: sortOption ?? this.sortOption,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        assets,
        categories,
        warrantyStatusByAssetId,
        searchQuery,
        selectedCategoryId,
        selectedCondition,
        selectedWarrantyStatus,
        minPrice,
        maxPrice,
        purchaseStartDate,
        purchaseEndDate,
        sortOption,
        errorMessage,
      ];
}
