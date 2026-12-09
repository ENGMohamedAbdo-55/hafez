import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafez/core/database/database_service.dart';
import 'package:hafez/core/database/hive/default_category_seeder.dart';
import 'package:hafez/core/di/injection_container.dart';
import 'package:hafez/core/services/entitlement_service.dart';
import 'package:hafez/core/services/home_widget_service.dart';
import 'package:hafez/core/services/pdf_report_service.dart';
import 'package:hafez/core/utils/validators/app_validators.dart';
import 'package:hafez/features/assets/domain/entities/asset_entity.dart';
import 'package:hafez/features/assets/domain/repositories/asset_repository.dart';
import 'package:hafez/features/dashboard/domain/usecases/get_expense_analytics_usecase.dart';
import 'package:hafez/features/maintenance/domain/entities/maintenance_entity.dart';
import 'package:hafez/features/maintenance/domain/repositories/maintenance_repository.dart';
import 'package:hafez/features/warranties/domain/entities/warranty_entity.dart';

import '../helpers/fake_notification_gateway.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hafez_p3_test_');
    await configureDependencies(
      testDatabasePath: tempDir.path,
      testMediaRootPath: tempDir.path,
      notificationGatewayOverride: FakeNotificationGateway(),
    );
  });

  tearDown(() async {
    await sl<DatabaseService>().close();
    await sl.reset();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('PdfReportService generates valid PDF bytes for all report types',
      () async {
    final pdfService = sl<PdfReportService>();
    final now = DateTime(2026, 6, 15);
    final asset = AssetEntity(
      id: 'a1',
      name: 'LG Fridge',
      categoryId: DefaultCategorySeeder.kitchenAppliancesId,
      brand: 'LG',
      purchasePrice: 28000,
      purchaseDate: now,
      condition: 'new',
      createdAt: now,
      updatedAt: now,
    );
    final warranty = WarrantyEntity(
      id: 'w1',
      assetId: 'a1',
      startDate: now,
      endDate: now.add(const Duration(days: 365)),
      provider: 'LG Egypt',
      createdAt: now,
      updatedAt: now,
    );
    final mnt = MaintenanceEntity(
      id: 'm1',
      assetId: 'a1',
      title: 'Thermostat check',
      description: 'OK',
      cost: 300,
      maintenanceDate: now,
      createdAt: now,
    );

    final bytesEn = await pdfService.generateCompleteAssetsReport(
      assets: <AssetEntity>[asset],
      categoriesById: const {},
      warrantiesByAssetId: <String, WarrantyEntity>{'a1': warranty},
      currencyCode: 'EGP',
      localeCode: 'en',
    );
    expect(utf8.decode(bytesEn.take(5).toList()), '%PDF-');

    final singleBytes = await pdfService.generateSingleAssetReport(
      asset: asset,
      category: null,
      warranty: warranty,
      maintenanceList: <MaintenanceEntity>[mnt],
      currencyCode: 'EGP',
      localeCode: 'en',
    );
    expect(utf8.decode(singleBytes.take(5).toList()), '%PDF-');

    final analytics = ExpenseAnalyticsData(
      totalPurchaseCost: 28000,
      totalMaintenanceCost: 300,
      totalOwnershipCost: 28300,
      byAsset: <AssetCostBreakdown>[
        AssetCostBreakdown(
          asset: asset,
          maintenanceCost: 300,
          maintenanceCount: 1,
        ),
      ],
      byCategory: const [],
      monthlyMaintenance: <PeriodCostPoint>[
        PeriodCostPoint(periodDate: now, label: '6/26', amount: 300),
      ],
      yearlyMaintenance: <PeriodCostPoint>[
        PeriodCostPoint(periodDate: DateTime(2026), label: '2026', amount: 300),
      ],
      activeWarranties: 1,
      expiringWarranties: 0,
      expiredWarranties: 0,
    );

    for (final type in <ReportType>[
      ReportType.expenses,
      ReportType.monthlyExpenses,
      ReportType.yearlyExpenses,
    ]) {
      final bytes = await pdfService.generateExpenseReport(
        analytics: analytics,
        reportType: type,
        currencyCode: 'EGP',
        localeCode: 'en',
      );
      expect(utf8.decode(bytes.take(5).toList()), '%PDF-');
    }
  });

  test('HomeWidgetSyncService writes widget snapshot JSON', () async {
    final now = DateTime.now();
    await sl<AssetRepository>().saveAsset(
      AssetEntity(
        id: 'a1',
        name: 'AC Unit',
        categoryId: DefaultCategorySeeder.homeAppliancesId,
        purchasePrice: 19000,
        purchaseDate: now,
        condition: 'new',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await sl<MaintenanceRepository>().saveMaintenance(
      MaintenanceEntity(
        id: 'm1',
        assetId: 'a1',
        title: 'Filter wash',
        description: '',
        cost: 150,
        maintenanceDate: now,
        nextMaintenanceDate: now.add(const Duration(days: 30)),
        createdAt: now,
      ),
    );

    await sl<HomeWidgetSyncService>().syncSnapshot();

    final snapshotFile = File(
      '${tempDir.path}${Platform.pathSeparator}hafez_media${Platform.pathSeparator}home_widget_snapshot.json',
    );
    expect(snapshotFile.existsSync(), isTrue);
    final decoded =
        jsonDecode(await snapshotFile.readAsString()) as Map<String, dynamic>;
    expect((decoded['upcomingMaintenance'] as List).length, 1);
  });

  test('EntitlementService and PIN validator behave cleanly', () {
    final entitlement = sl<EntitlementService>();
    expect(entitlement.currentTier, EntitlementTier.free);
    expect(entitlement.isFeatureEnabled(PremiumFeature.advancedPdfReports), isTrue);

    expect(AppValidators.validatePin('1234'), isNull);
    expect(AppValidators.validatePin('123456'), isNull);
    expect(AppValidators.validatePin('123'), 'validation.invalid_pin');
    expect(AppValidators.validatePin('12ab'), 'validation.invalid_pin');
  });
}
