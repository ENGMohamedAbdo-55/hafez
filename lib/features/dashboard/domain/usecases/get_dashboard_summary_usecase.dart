import 'package:dartz/dartz.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../../../../core/utils/helpers/warranty_calculator.dart';
import '../../../assets/domain/entities/asset_entity.dart';
import '../../../assets/domain/entities/category_entity.dart';
import '../../../assets/domain/repositories/asset_repository.dart';
import '../../../maintenance/domain/repositories/maintenance_repository.dart';
import '../../../reminders/domain/repositories/reminder_repository.dart';
import '../../../warranties/domain/entities/warranty_entity.dart';
import '../../../warranties/domain/repositories/warranty_repository.dart';
import '../entities/dashboard_summary.dart';

/// Aggregates real statistics from local repositories for the Dashboard.
class GetDashboardSummaryUseCase {
  const GetDashboardSummaryUseCase({
    required this._assetRepository,
    required this._warrantyRepository,
    required this._maintenanceRepository,
    required this._reminderRepository,
  });

  final AssetRepository _assetRepository;
  final WarrantyRepository _warrantyRepository;
  final MaintenanceRepository _maintenanceRepository;
  final ReminderRepository _reminderRepository;

  Future<Either<Failure, DashboardSummary>> call({DateTime? now}) async {
    final referenceNow = now ?? DateTime.now();
    final todayDateOnly = WarrantyCalculator.dateOnly(referenceNow);

    final assetsRes = await _assetRepository.getAssets();
    if (assetsRes.isLeft()) {
      return Left<Failure, DashboardSummary>(
        assetsRes.fold((f) => f, (_) => const DatabaseFailure('Unknown error')),
      );
    }

    final categoriesRes = await _assetRepository.getCategories();
    final warrantiesRes = await _warrantyRepository.getWarranties();
    final maintenanceRes = await _maintenanceRepository.getMaintenanceList();
    final remindersRes = await _reminderRepository.getReminders();

    final assets = assetsRes.getOrElse(() => const <AssetEntity>[]);
    final categories = categoriesRes.getOrElse(() => const <CategoryEntity>[]);
    final warranties = warrantiesRes.getOrElse(() => const <WarrantyEntity>[]);
    final maintenance = maintenanceRes.getOrElse(() => const []);
    final reminders = remindersRes.getOrElse(() => const []);

    final assetsById = <String, AssetEntity>{
      for (final a in assets) a.id: a,
    };
    final categoriesById = <String, CategoryEntity>{
      for (final c in categories) c.id: c,
    };

    var activeCount = 0;
    var expiringCount = 0;
    var expiredCount = 0;
    final expiringItems = <WarrantyEntity>[];

    for (final warranty in warranties) {
      final status = WarrantyCalculator.calculateStatus(
        warranty.endDate,
        referenceDate: referenceNow,
      );
      switch (status) {
        case WarrantyStatus.active:
          activeCount++;
        case WarrantyStatus.expiringSoon:
          expiringCount++;
          expiringItems.add(warranty);
        case WarrantyStatus.expired:
          expiredCount++;
      }
    }

    final totalAssetValue =
        assets.fold<double>(0, (sum, a) => sum + a.purchasePrice);

    final totalMaintenanceCost =
        maintenance.fold<double>(0, (sum, m) => sum + m.cost);

    final upcomingMaintenanceCount = maintenance.where((m) {
      final next = m.nextMaintenanceDate;
      if (next == null) return false;
      final nextOnly = WarrantyCalculator.dateOnly(next);
      return !nextOnly.isBefore(todayDateOnly);
    }).length;

    final upcomingReminders = reminders
        .where((r) => !r.isCompleted)
        .toList()
      ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));

    final recentAssets = List<AssetEntity>.from(assets)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Right<Failure, DashboardSummary>(
      DashboardSummary(
        totalAssets: assets.length,
        totalAssetValue: totalAssetValue,
        activeWarranties: activeCount,
        expiringWarranties: expiringCount,
        expiredWarranties: expiredCount,
        upcomingMaintenanceCount: upcomingMaintenanceCount,
        totalMaintenanceCost: totalMaintenanceCost,
        recentAssets: recentAssets.take(5).toList(),
        upcomingReminders: upcomingReminders.take(5).toList(),
        expiringWarrantyItems: expiringItems.take(5).toList(),
        categoriesById: categoriesById,
        assetsById: assetsById,
      ),
    );
  }
}
