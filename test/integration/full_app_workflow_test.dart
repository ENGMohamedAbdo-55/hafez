import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafez/core/database/database_service.dart';
import 'package:hafez/core/database/hive/default_category_seeder.dart';
import 'package:hafez/core/di/injection_container.dart';
import 'package:hafez/core/services/app_services.dart';
import 'package:hafez/core/services/backup_service.dart';
import 'package:hafez/features/assets/domain/repositories/asset_repository.dart';
import 'package:hafez/features/assets/presentation/cubit/assets_cubit.dart';
import 'package:hafez/features/dashboard/presentation/cubit/dashboard_cubit.dart';
import 'package:hafez/features/maintenance/presentation/cubit/maintenance_cubit.dart';
import 'package:hafez/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:hafez/features/warranties/presentation/cubit/warranties_cubit.dart';

import '../helpers/fake_notification_gateway.dart';

void main() {
  late Directory tempDir;
  late FakeNotificationGateway fakeNotifications;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hafez_e2e_test_');
    fakeNotifications = FakeNotificationGateway();
    await configureDependencies(
      testDatabasePath: tempDir.path,
      testMediaRootPath: tempDir.path,
      notificationGatewayOverride: fakeNotifications,
    );
  });

  tearDown(() async {
    await sl<DatabaseService>().close();
    await sl.reset();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('Full workflow: asset -> warranty -> maintenance -> reminder -> restart -> backup -> restore',
      () async {
    final assetsCubit = sl<AssetsCubit>();
    final warrantiesCubit = sl<WarrantiesCubit>();
    final maintenanceCubit = sl<MaintenanceCubit>();
    final remindersCubit = sl<RemindersCubit>();
    final now = DateTime.now();

    // 1. Add new asset
    await assetsCubit.loadAssets();
    expect(
      await assetsCubit.saveAsset(
        name: 'Sharp Microwave',
        categoryId: DefaultCategorySeeder.kitchenAppliancesId,
        brand: 'Sharp',
        purchasePrice: 7500,
        purchaseDate: now,
        condition: 'new',
      ),
      isTrue,
    );
    final assetId = assetsCubit.state.assets.first.id;

    // 2. Add warranty
    expect(
      await warrantiesCubit.saveWarranty(
        assetId: assetId,
        startDate: now,
        endDate: now.add(const Duration(days: 365)),
        provider: 'El-Araby',
      ),
      isNull,
    );

    // 3. Add maintenance record
    expect(
      await maintenanceCubit.saveMaintenance(
        assetId: assetId,
        title: 'Turntable motor replacement',
        description: 'Replaced motor',
        cost: 450,
        maintenanceDate: now,
      ),
      isNull,
    );

    // 4. Create reminder
    expect(
      await remindersCubit.saveReminder(
        assetId: assetId,
        title: 'Inspect door seal',
        description: 'Monthly check',
        scheduledDate: now.add(const Duration(days: 10)),
      ),
      isNull,
    );

    // 5. Simulate app restart
    await sl<DatabaseService>().close();
    final restartNotifications = FakeNotificationGateway();
    await configureDependencies(
      testDatabasePath: tempDir.path,
      testMediaRootPath: tempDir.path,
      notificationGatewayOverride: restartNotifications,
    );
    await sl<AppServices>().reconcileNotifications();

    // 6. Verify persisted data & reconciled notifications
    final dashboardCubit = sl<DashboardCubit>();
    await dashboardCubit.loadDashboard();
    final summary = dashboardCubit.state.summary!;
    expect(summary.totalAssets, 1);
    expect(summary.activeWarranties, 1);
    expect(summary.totalMaintenanceCost, 450);
    expect(summary.upcomingReminders.length, 1);
    expect(restartNotifications.scheduled, isNotEmpty);

    // 7. Export backup
    final backupRes = await sl<BackupService>().createBackupBytes();
    expect(backupRes.isRight(), isTrue);
    final backupFile =
        File('${tempDir.path}${Platform.pathSeparator}full.hafezbackup');
    await backupFile.writeAsBytes(backupRes.getOrElse(() => throw Exception()));

    // Clear data to simulate fresh device
    await sl<AppServices>().clearAllApplicationData();
    expect(
      (await sl<AssetRepository>().getAssets()).getOrElse(() => const []),
      isEmpty,
    );

    // 8. Restore backup
    final restoreRes =
        await sl<BackupService>().restoreFromFile(backupFile.path);
    expect(restoreRes.isRight(), isTrue);

    // 9. Verify restored data
    final restoredDashboard = sl<DashboardCubit>();
    await restoredDashboard.loadDashboard();
    final restoredSummary = restoredDashboard.state.summary!;
    expect(restoredSummary.totalAssets, 1);
    expect(restoredSummary.recentAssets.first.name, 'Sharp Microwave');
    expect(restoredSummary.activeWarranties, 1);
    expect(restoredSummary.totalMaintenanceCost, 450);
    expect(restoredSummary.upcomingReminders.length, 1);
  });
}
