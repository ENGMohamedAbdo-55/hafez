import 'package:equatable/equatable.dart';
import '../../../assets/domain/entities/asset_entity.dart';
import '../../domain/entities/maintenance_entity.dart';

enum MaintenanceStatus { initial, loading, loaded, error }

class MaintenanceState extends Equatable {
  const MaintenanceState({
    this.status = MaintenanceStatus.initial,
    this.records = const <MaintenanceEntity>[],
    this.assetsById = const <String, AssetEntity>{},
    this.selectedAssetId,
    this.startDateFilter,
    this.endDateFilter,
    this.minCostFilter,
    this.maxCostFilter,
    this.errorMessage,
  });

  final MaintenanceStatus status;
  final List<MaintenanceEntity> records;
  final Map<String, AssetEntity> assetsById;
  final String? selectedAssetId;
  final DateTime? startDateFilter;
  final DateTime? endDateFilter;
  final double? minCostFilter;
  final double? maxCostFilter;
  final String? errorMessage;

  List<MaintenanceEntity> get filteredRecords {
    return records.where((record) {
      if (selectedAssetId != null && record.assetId != selectedAssetId) {
        return false;
      }
      if (startDateFilter != null) {
        final start = DateTime(
          startDateFilter!.year,
          startDateFilter!.month,
          startDateFilter!.day,
        );
        final d = DateTime(
          record.maintenanceDate.year,
          record.maintenanceDate.month,
          record.maintenanceDate.day,
        );
        if (d.isBefore(start)) return false;
      }
      if (endDateFilter != null) {
        final end = DateTime(
          endDateFilter!.year,
          endDateFilter!.month,
          endDateFilter!.day,
        );
        final d = DateTime(
          record.maintenanceDate.year,
          record.maintenanceDate.month,
          record.maintenanceDate.day,
        );
        if (d.isAfter(end)) return false;
      }
      if (minCostFilter != null && record.cost < minCostFilter!) {
        return false;
      }
      if (maxCostFilter != null && record.cost > maxCostFilter!) {
        return false;
      }
      return true;
    }).toList();
  }

  double get totalFilteredCost =>
      filteredRecords.fold<double>(0, (sum, r) => sum + r.cost);

  double get totalAllCost =>
      records.fold<double>(0, (sum, r) => sum + r.cost);

  MaintenanceState copyWith({
    MaintenanceStatus? status,
    List<MaintenanceEntity>? records,
    Map<String, AssetEntity>? assetsById,
    String? selectedAssetId,
    bool clearSelectedAsset = false,
    DateTime? startDateFilter,
    bool clearStartDate = false,
    DateTime? endDateFilter,
    bool clearEndDate = false,
    double? minCostFilter,
    bool clearMinCost = false,
    double? maxCostFilter,
    bool clearMaxCost = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return MaintenanceState(
      status: status ?? this.status,
      records: records ?? this.records,
      assetsById: assetsById ?? this.assetsById,
      selectedAssetId: clearSelectedAsset
          ? null
          : (selectedAssetId ?? this.selectedAssetId),
      startDateFilter:
          clearStartDate ? null : (startDateFilter ?? this.startDateFilter),
      endDateFilter:
          clearEndDate ? null : (endDateFilter ?? this.endDateFilter),
      minCostFilter:
          clearMinCost ? null : (minCostFilter ?? this.minCostFilter),
      maxCostFilter:
          clearMaxCost ? null : (maxCostFilter ?? this.maxCostFilter),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        records,
        assetsById,
        selectedAssetId,
        startDateFilter,
        endDateFilter,
        minCostFilter,
        maxCostFilter,
        errorMessage,
      ];
}
