import 'package:equatable/equatable.dart';

import '../../../assets/domain/entities/asset_entity.dart';
import '../../../assets/domain/entities/category_entity.dart';
import '../../../reminders/domain/entities/reminder_entity.dart';
import '../../../warranties/domain/entities/warranty_entity.dart';

class DashboardSummary extends Equatable {
  const DashboardSummary({
    required this.totalAssets,
    required this.totalAssetValue,
    required this.activeWarranties,
    required this.expiringWarranties,
    required this.expiredWarranties,
    required this.upcomingMaintenanceCount,
    required this.totalMaintenanceCost,
    required this.recentAssets,
    required this.upcomingReminders,
    required this.expiringWarrantyItems,
    required this.categoriesById,
    required this.assetsById,
  });

  final int totalAssets;
  final double totalAssetValue;
  final int activeWarranties;
  final int expiringWarranties;
  final int expiredWarranties;
  final int upcomingMaintenanceCount;
  final double totalMaintenanceCost;
  final List<AssetEntity> recentAssets;
  final List<ReminderEntity> upcomingReminders;
  final List<WarrantyEntity> expiringWarrantyItems;
  final Map<String, CategoryEntity> categoriesById;
  final Map<String, AssetEntity> assetsById;

  @override
  List<Object?> get props => <Object?>[
        totalAssets,
        totalAssetValue,
        activeWarranties,
        expiringWarranties,
        expiredWarranties,
        upcomingMaintenanceCount,
        totalMaintenanceCost,
        recentAssets,
        upcomingReminders,
        expiringWarrantyItems,
        categoriesById,
        assetsById,
      ];
}
