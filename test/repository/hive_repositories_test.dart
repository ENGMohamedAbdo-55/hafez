import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafez/core/database/database_service.dart';
import 'package:hafez/core/database/hive/default_category_seeder.dart';
import 'package:hafez/core/di/injection_container.dart';
import 'package:hafez/core/services/app_services.dart';
import 'package:hafez/features/assets/domain/entities/asset_entity.dart';
import 'package:hafez/features/assets/domain/repositories/asset_repository.dart';
import 'package:hafez/features/maintenance/domain/entities/maintenance_entity.dart';
import 'package:hafez/features/maintenance/domain/repositories/maintenance_repository.dart';
import 'package:hafez/features/reminders/domain/entities/reminder_entity.dart';
import 'package:hafez/features/reminders/domain/repositories/reminder_repository.dart';
import 'package:hafez/features/warranties/domain/entities/warranty_entity.dart';
import 'package:hafez/features/warranties/domain/repositories/warranty_repository.dart';

import '../helpers/fake_notification_gateway.dart';

void main() {
  late Directory tempDir;
  late FakeNotificationGateway fakeNotifications;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hafez_repo_test_');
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

  test('seeds 5 default categories and prevents deleting default categories',
      () async {
    final repo = sl<AssetRepository>();
    final categoriesRes = await repo.getCategories();
    final categories = categoriesRes.getOrElse(() => const []);
    expect(categories.length, 5);

    final deleteDefaultRes =
        await repo.deleteCategory(DefaultCategorySeeder.homeAppliancesId);
    expect(deleteDefaultRes.isLeft(), isTrue);
  });

  test('persists asset, warranty, maintenance, reminder across DB restart',
      () async {
    final assetRepo = sl<AssetRepository>();
    final warrantyRepo = sl<WarrantyRepository>();
    final maintenanceRepo = sl<MaintenanceRepository>();
    final reminderRepo = sl<ReminderRepository>();
    final now = DateTime.now();

    final asset = AssetEntity(
      id: 'a1',
      name: 'LG Washer',
      categoryId: DefaultCategorySeeder.homeAppliancesId,
      brand: 'LG',
      purchasePrice: 18500,
      purchaseDate: now,
      condition: 'new',
      createdAt: now,
      updatedAt: now,
    );
    expect((await assetRepo.saveAsset(asset)).isRight(), isTrue);

    final warranty = WarrantyEntity(
      id: 'w1',
      assetId: 'a1',
      startDate: now,
      endDate: now.add(const Duration(days: 365)),
      provider: 'LG Egypt',
      notificationId: 101,
      createdAt: now,
      updatedAt: now,
    );
    expect((await warrantyRepo.saveWarranty(warranty)).isRight(), isTrue);

    // Enforces 1 warranty per asset
    final duplicateWarranty = WarrantyEntity(
      id: 'w2',
      assetId: 'a1',
      startDate: now,
      endDate: now.add(const Duration(days: 100)),
      createdAt: now,
      updatedAt: now,
    );
    expect((await warrantyRepo.saveWarranty(duplicateWarranty)).isLeft(), isTrue);

    final maintenance = MaintenanceEntity(
      id: 'm1',
      assetId: 'a1',
      title: 'Drain pump clean',
      description: 'Routine',
      cost: 350,
      maintenanceDate: now,
      createdAt: now,
    );
    expect((await maintenanceRepo.saveMaintenance(maintenance)).isRight(), isTrue);

    final reminder = ReminderEntity(
      id: 'r1',
      assetId: 'a1',
      title: 'Check hose',
      description: '',
      scheduledDate: now.add(const Duration(days: 5)),
      notificationId: 202,
      isCompleted: false,
      isActive: true,
      createdAt: now,
    );
    expect((await reminderRepo.saveReminder(reminder)).isRight(), isTrue);

    await sl<AppServices>().reconcileNotifications();
    expect(fakeNotifications.scheduled.containsKey(202), isTrue);

    // Simulate app restart
    await sl<DatabaseService>().close();
    await configureDependencies(
      testDatabasePath: tempDir.path,
      testMediaRootPath: tempDir.path,
      notificationGatewayOverride: fakeNotifications,
    );

    final reloadedAssets =
        (await sl<AssetRepository>().getAssets()).getOrElse(() => const []);
    final reloadedWarranties =
        (await sl<WarrantyRepository>().getWarranties())
            .getOrElse(() => const []);
    final reloadedMaintenance =
        (await sl<MaintenanceRepository>().getMaintenanceByAsset('a1'))
            .getOrElse(() => const []);
    final reloadedReminders =
        (await sl<ReminderRepository>().getReminders())
            .getOrElse(() => const []);

    expect(reloadedAssets.length, 1);
    expect(reloadedAssets.first.name, 'LG Washer');
    expect(reloadedWarranties.length, 1);
    expect(reloadedMaintenance.length, 1);
    expect(reloadedReminders.length, 1);

    // Cascading safe asset deletion removes all linked data & cancels notifications
    await sl<AppServices>().deleteAssetSafely('a1');

    expect(
      (await sl<AssetRepository>().getAssets()).getOrElse(() => const []),
      isEmpty,
    );
    expect(
      (await sl<WarrantyRepository>().getWarranties())
          .getOrElse(() => const []),
      isEmpty,
    );
    expect(
      (await sl<MaintenanceRepository>().getMaintenanceList())
          .getOrElse(() => const []),
      isEmpty,
    );
    expect(
      (await sl<ReminderRepository>().getReminders())
          .getOrElse(() => const []),
      isEmpty,
    );
    expect(fakeNotifications.cancelledIds, containsAll(<int>[101, 202]));
  });
}
