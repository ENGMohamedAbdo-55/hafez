import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../../../../core/utils/helpers/warranty_calculator.dart';
import '../../../assets/domain/entities/asset_entity.dart';
import '../../../assets/domain/entities/category_entity.dart';
import '../../../assets/domain/repositories/asset_repository.dart';
import '../../../maintenance/domain/entities/maintenance_entity.dart';
import '../../../maintenance/domain/repositories/maintenance_repository.dart';
import '../../../warranties/domain/entities/warranty_entity.dart';
import '../../../warranties/domain/repositories/warranty_repository.dart';

class AssetCostBreakdown extends Equatable {
  const AssetCostBreakdown({
    required this.asset,
    required this.maintenanceCost,
    required this.maintenanceCount,
  });

  final AssetEntity asset;
  final double maintenanceCost;
  final int maintenanceCount;

  double get ownershipCost => asset.purchasePrice + maintenanceCost;

  @override
  List<Object?> get props => <Object?>[asset, maintenanceCost, maintenanceCount];
}

class CategoryCostBreakdown extends Equatable {
  const CategoryCostBreakdown({
    required this.category,
    required this.purchaseCost,
    required this.maintenanceCost,
    required this.assetCount,
  });

  final CategoryEntity category;
  final double purchaseCost;
  final double maintenanceCost;
  final int assetCount;

  @override
  List<Object?> get props =>
      <Object?>[category, purchaseCost, maintenanceCost, assetCount];
}

class PeriodCostPoint extends Equatable {
  const PeriodCostPoint({
    required this.periodDate,
    required this.label,
    required this.amount,
  });

  final DateTime periodDate;
  final String label;
  final double amount;

  @override
  List<Object?> get props => <Object?>[periodDate, label, amount];
}

class ExpenseAnalyticsData extends Equatable {
  const ExpenseAnalyticsData({
    required this.totalPurchaseCost,
    required this.totalMaintenanceCost,
    required this.totalOwnershipCost,
    required this.byAsset,
    required this.byCategory,
    required this.monthlyMaintenance,
    required this.yearlyMaintenance,
    required this.activeWarranties,
    required this.expiringWarranties,
    required this.expiredWarranties,
  });

  final double totalPurchaseCost;
  final double totalMaintenanceCost;
  final double totalOwnershipCost;
  final List<AssetCostBreakdown> byAsset;
  final List<CategoryCostBreakdown> byCategory;
  final List<PeriodCostPoint> monthlyMaintenance;
  final List<PeriodCostPoint> yearlyMaintenance;
  final int activeWarranties;
  final int expiringWarranties;
  final int expiredWarranties;

  @override
  List<Object?> get props => <Object?>[
        totalPurchaseCost,
        totalMaintenanceCost,
        totalOwnershipCost,
        byAsset,
        byCategory,
        monthlyMaintenance,
        yearlyMaintenance,
        activeWarranties,
        expiringWarranties,
        expiredWarranties,
      ];
}

/// Computes all financial and warranty analytics strictly from Hive repositories.
class GetExpenseAnalyticsUseCase {
  const GetExpenseAnalyticsUseCase({
    required this._assetRepository,
    required this._maintenanceRepository,
    required this._warrantyRepository,
  });

  final AssetRepository _assetRepository;
  final MaintenanceRepository _maintenanceRepository;
  final WarrantyRepository _warrantyRepository;

  Future<Either<Failure, ExpenseAnalyticsData>> call({DateTime? now}) async {
    final assetsRes = await _assetRepository.getAssets();
    if (assetsRes.isLeft()) {
      return Left<Failure, ExpenseAnalyticsData>(
        assetsRes.fold((f) => f, (_) => const DatabaseFailure('Unknown error')),
      );
    }

    final categoriesRes = await _assetRepository.getCategories();
    final maintenanceRes = await _maintenanceRepository.getMaintenanceList();
    final warrantiesRes = await _warrantyRepository.getWarranties();

    final assets = assetsRes.getOrElse(() => const <AssetEntity>[]);
    final categories = categoriesRes.getOrElse(() => const <CategoryEntity>[]);
    final maintenance =
        maintenanceRes.getOrElse(() => const <MaintenanceEntity>[]);
    final warranties = warrantiesRes.getOrElse(() => const <WarrantyEntity>[]);

    final assetsById = <String, AssetEntity>{for (final a in assets) a.id: a};

    final totalPurchaseCost =
        assets.fold<double>(0, (sum, a) => sum + a.purchasePrice);
    final totalMaintenanceCost =
        maintenance.fold<double>(0, (sum, m) => sum + m.cost);

    // By Asset
    final mntSumByAsset = <String, double>{};
    final mntCountByAsset = <String, int>{};
    for (final m in maintenance) {
      mntSumByAsset[m.assetId] = (mntSumByAsset[m.assetId] ?? 0) + m.cost;
      mntCountByAsset[m.assetId] = (mntCountByAsset[m.assetId] ?? 0) + 1;
    }

    final byAsset = assets
        .map(
          (a) => AssetCostBreakdown(
            asset: a,
            maintenanceCost: mntSumByAsset[a.id] ?? 0,
            maintenanceCount: mntCountByAsset[a.id] ?? 0,
          ),
        )
        .toList()
      ..sort((a, b) => b.maintenanceCost.compareTo(a.maintenanceCost));

    // By Category
    final purchaseByCat = <String, double>{};
    final assetCountByCat = <String, int>{};
    final mntByCat = <String, double>{};
    for (final a in assets) {
      purchaseByCat[a.categoryId] =
          (purchaseByCat[a.categoryId] ?? 0) + a.purchasePrice;
      assetCountByCat[a.categoryId] =
          (assetCountByCat[a.categoryId] ?? 0) + 1;
    }
    for (final m in maintenance) {
      final asset = assetsById[m.assetId];
      if (asset != null) {
        mntByCat[asset.categoryId] =
            (mntByCat[asset.categoryId] ?? 0) + m.cost;
      }
    }

    final byCategory = categories
        .map(
          (cat) => CategoryCostBreakdown(
            category: cat,
            purchaseCost: purchaseByCat[cat.id] ?? 0,
            maintenanceCost: mntByCat[cat.id] ?? 0,
            assetCount: assetCountByCat[cat.id] ?? 0,
          ),
        )
        .where((c) => c.assetCount > 0 || c.maintenanceCost > 0)
        .toList()
      ..sort((a, b) => b.maintenanceCost.compareTo(a.maintenanceCost));

    // Monthly Maintenance (last 6 months up to reference date)
    final ref = now ?? DateTime.now();
    final monthTotals = <DateTime, double>{};
    for (var i = 5; i >= 0; i--) {
      final mDate = DateTime(ref.year, ref.month - i, 1);
      monthTotals[mDate] = 0;
    }
    final yearlyTotals = <int, double>{};
    for (final m in maintenance) {
      final key = DateTime(m.maintenanceDate.year, m.maintenanceDate.month, 1);
      if (monthTotals.containsKey(key)) {
        monthTotals[key] = (monthTotals[key] ?? 0) + m.cost;
      }
      yearlyTotals[m.maintenanceDate.year] =
          (yearlyTotals[m.maintenanceDate.year] ?? 0) + m.cost;
    }

    final monthlyMaintenance = monthTotals.entries
        .map(
          (e) => PeriodCostPoint(
            periodDate: e.key,
            label: '${e.key.month}/${e.key.year % 100}',
            amount: e.value,
          ),
        )
        .toList();

    final yearlyMaintenance = (yearlyTotals.entries.toList()
          ..sort((a, b) => b.key.compareTo(a.key)))
        .map(
          (e) => PeriodCostPoint(
            periodDate: DateTime(e.key),
            label: '${e.key}',
            amount: e.value,
          ),
        )
        .toList();

    var activeW = 0;
    var expiringW = 0;
    var expiredW = 0;
    for (final w in warranties) {
      switch (WarrantyCalculator.calculateStatus(w.endDate, referenceDate: ref)) {
        case WarrantyStatus.active:
          activeW++;
        case WarrantyStatus.expiringSoon:
          expiringW++;
        case WarrantyStatus.expired:
          expiredW++;
      }
    }

    return Right<Failure, ExpenseAnalyticsData>(
      ExpenseAnalyticsData(
        totalPurchaseCost: totalPurchaseCost,
        totalMaintenanceCost: totalMaintenanceCost,
        totalOwnershipCost: totalPurchaseCost + totalMaintenanceCost,
        byAsset: byAsset,
        byCategory: byCategory,
        monthlyMaintenance: monthlyMaintenance,
        yearlyMaintenance: yearlyMaintenance,
        activeWarranties: activeW,
        expiringWarranties: expiringW,
        expiredWarranties: expiredW,
      ),
    );
  }
}
