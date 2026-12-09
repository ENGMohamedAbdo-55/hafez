import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafez/core/database/database_service.dart';
import 'package:hafez/core/database/hive/default_category_seeder.dart';
import 'package:hafez/core/di/injection_container.dart';
import 'package:hafez/features/assets/presentation/cubit/assets_cubit.dart';
import 'package:hafez/features/assets/presentation/cubit/assets_state.dart';
import 'package:hafez/features/dashboard/presentation/cubit/dashboard_cubit.dart';
import 'package:hafez/features/dashboard/presentation/cubit/dashboard_state.dart';
import 'package:hafez/features/maintenance/presentation/cubit/maintenance_cubit.dart';
import 'package:hafez/features/reminders/presentation/cubit/reminders_cubit.dart';
import 'package:hafez/features/settings/domain/entities/app_settings_entity.dart';
import 'package:hafez/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:hafez/features/warranties/presentation/cubit/warranties_cubit.dart';

import '../helpers/fake_notification_gateway.dart';

void main() {
  late Directory tempDir;
  late FakeNotificationGateway fakeNotifications;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hafez_cubit_test_');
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

  test('Cubits load initial state, save records, and update Dashboard summary',
      () async {
    final assetsCubit = sl<AssetsCubit>();
    final warrantiesCubit = sl<WarrantiesCubit>();
    final maintenanceCubit = sl<MaintenanceCubit>();
    final remindersCubit = sl<RemindersCubit>();
    final dashboardCubit = sl<DashboardCubit>();
    final settingsCubit = sl<SettingsCubit>();

    expect(assetsCubit.state.status, AssetsStatus.initial);
    expect(dashboardCubit.state.status, DashboardStatus.initial);

    await settingsCubit.loadSettings();
    expect(settingsCubit.state.settings.localeCode, 'ar');
    expect(settingsCubit.state.settings.currencyCode, 'EGP');

    await settingsCubit.updateTheme(AppThemePreference.dark);
    expect(
      settingsCubit.state.settings.themePreference,
      AppThemePreference.dark,
    );

    await assetsCubit.loadAssets();
    expect(assetsCubit.state.status, AssetsStatus.loaded);
    expect(assetsCubit.state.assets, isEmpty);

    final savedAsset = await assetsCubit.saveAsset(
      name: 'Carrier AC',
      categoryId: DefaultCategorySeeder.homeAppliancesId,
      brand: 'Carrier',
      purchasePrice: 24000,
      purchaseDate: DateTime(2026, 2, 1),
      condition: 'new',
    );
    expect(savedAsset, isTrue);
    expect(assetsCubit.state.assets.length, 1);

    final assetId = assetsCubit.state.assets.first.id;
    final now = DateTime.now();

    final warrantyErr = await warrantiesCubit.saveWarranty(
      assetId: assetId,
      startDate: now,
      endDate: now.add(const Duration(days: 15)),
      provider: 'Miraco',
    );
    expect(warrantyErr, isNull);

    final mntErr = await maintenanceCubit.saveMaintenance(
      assetId: assetId,
      title: 'Filter cleaning',
      description: 'Annual check',
      cost: 400,
      maintenanceDate: now,
      nextMaintenanceDate: now.add(const Duration(days: 90)),
    );
    expect(mntErr, isNull);

    final remErr = await remindersCubit.saveReminder(
      assetId: assetId,
      title: 'Clean AC indoor filter',
      description: '',
      scheduledDate: now.add(const Duration(days: 10)),
    );
    expect(remErr, isNull);

    await dashboardCubit.loadDashboard();
    expect(dashboardCubit.state.status, DashboardStatus.loaded);

    final summary = dashboardCubit.state.summary!;
    expect(summary.totalAssets, 1);
    expect(summary.totalAssetValue, 24000);
    expect(summary.expiringWarranties, 1);
    expect(summary.totalMaintenanceCost, 400);
    expect(summary.upcomingMaintenanceCount, 1);
    expect(summary.upcomingReminders.length, 1);
  });
}
