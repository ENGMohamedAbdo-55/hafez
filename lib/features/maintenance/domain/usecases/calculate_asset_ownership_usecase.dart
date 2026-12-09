import 'package:equatable/equatable.dart';
import '../entities/maintenance_entity.dart';

class AssetOwnershipSummary extends Equatable {
  const AssetOwnershipSummary({
    required this.purchasePrice,
    required this.totalMaintenanceCost,
    required this.totalOwnershipCost,
    required this.maintenanceCount,
  });

  final double purchasePrice;
  final double totalMaintenanceCost;
  final double totalOwnershipCost;
  final int maintenanceCount;

  @override
  List<Object?> get props => <Object?>[
        purchasePrice,
        totalMaintenanceCost,
        totalOwnershipCost,
        maintenanceCount,
      ];
}

/// Pure domain calculation for asset maintenance totals and ownership cost.
class CalculateAssetOwnershipUseCase {
  const CalculateAssetOwnershipUseCase();

  AssetOwnershipSummary call({
    required double purchasePrice,
    required List<MaintenanceEntity> maintenanceRecords,
  }) {
    final maintenanceSum = maintenanceRecords.fold<double>(
      0,
      (sum, record) => sum + record.cost,
    );
    return AssetOwnershipSummary(
      purchasePrice: purchasePrice,
      totalMaintenanceCost: maintenanceSum,
      totalOwnershipCost: purchasePrice + maintenanceSum,
      maintenanceCount: maintenanceRecords.length,
    );
  }
}
