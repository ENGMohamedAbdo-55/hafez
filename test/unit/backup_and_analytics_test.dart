import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hafez/core/database/database_service.dart';
import 'package:hafez/core/database/hive/default_category_seeder.dart';
import 'package:hafez/core/di/injection_container.dart';
import 'package:hafez/core/services/backup_service.dart';
import 'package:hafez/core/services/file_storage_service.dart';
import 'package:hafez/features/assets/domain/entities/asset_entity.dart';
import 'package:hafez/features/assets/domain/repositories/asset_repository.dart';
import 'package:hafez/features/dashboard/domain/usecases/get_expense_analytics_usecase.dart';
import 'package:hafez/features/documents/domain/entities/document_entity.dart';
import 'package:hafez/features/documents/domain/repositories/document_repository.dart';
import 'package:hafez/features/maintenance/domain/entities/maintenance_entity.dart';
import 'package:hafez/features/maintenance/domain/repositories/maintenance_repository.dart';

import '../helpers/fake_notification_gateway.dart';

void main() {
  late Directory tempDir;
  late FakeNotificationGateway fakeNotifications;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hafez_p2_test_');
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

  test('BackupService exports and restores full state + media safely',
      () async {
    final now = DateTime(2026, 6, 15, 10);
    final storage = sl<FileStorageService>();

    // Create source sample image and document files
    final srcImg = File('${tempDir.path}${Platform.pathSeparator}sample.jpg');
    await srcImg.writeAsBytes(<int>[1, 2, 3, 4, 5]);
    final storedImg = await storage.saveAssetImage(srcImg.path);

    final srcDoc = File('${tempDir.path}${Platform.pathSeparator}invoice.pdf');
    await srcDoc.writeAsBytes(utf8.encode('%PDF-1.4 fake'));
    final storedDoc = await storage.saveDocumentFile(srcDoc.path);

    await sl<AssetRepository>().saveAsset(
      AssetEntity(
        id: 'asset-1',
        name: 'Bosch Dishwasher',
        categoryId: DefaultCategorySeeder.kitchenAppliancesId,
        purchasePrice: 26000,
        purchaseDate: now,
        condition: 'new',
        imagePath: storedImg,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await sl<MaintenanceRepository>().saveMaintenance(
      MaintenanceEntity(
        id: 'mnt-1',
        assetId: 'asset-1',
        title: 'Salt refill & check',
        description: 'Routine',
        cost: 500,
        maintenanceDate: now,
        createdAt: now,
      ),
    );
    await sl<DocumentRepository>().saveDocument(
      DocumentEntity(
        id: 'doc-1',
        assetId: 'asset-1',
        name: 'Bosch Invoice',
        type: 'purchase_invoice',
        filePath: storedDoc,
        fileExtension: 'pdf',
        addedAt: now,
      ),
    );

    final backupRes = await sl<BackupService>().createBackupBytes();
    expect(backupRes.isRight(), isTrue);

    final backupFile =
        File('${tempDir.path}${Platform.pathSeparator}test.hafezbackup');
    await backupFile.writeAsBytes(backupRes.getOrElse(() => throw Exception()));

    // Clear all local data and verify empty
    await sl<DatabaseService>().clearAllUserData();
    expect(
      (await sl<AssetRepository>().getAssets()).getOrElse(() => const []),
      isEmpty,
    );

    // Restore from backup
    final restoreRes =
        await sl<BackupService>().restoreFromFile(backupFile.path);
    expect(restoreRes.isRight(), isTrue);

    final restoredAssets =
        (await sl<AssetRepository>().getAssets()).getOrElse(() => const []);
    final restoredDocs =
        (await sl<DocumentRepository>().getDocuments()).getOrElse(() => const []);
    expect(restoredAssets.length, 1);
    expect(restoredAssets.first.name, 'Bosch Dishwasher');
    expect(File(restoredAssets.first.imagePath!).existsSync(), isTrue);
    expect(restoredDocs.length, 1);
    expect(File(restoredDocs.first.filePath).existsSync(), isTrue);
  });

  test('BackupService rejects path traversal and tampered checksums safely',
      () async {
    final now = DateTime(2026, 6, 15);
    await sl<AssetRepository>().saveAsset(
      AssetEntity(
        id: 'keep-me',
        name: 'Keep Asset',
        categoryId: DefaultCategorySeeder.otherId,
        purchasePrice: 1000,
        purchaseDate: now,
        condition: 'good',
        createdAt: now,
        updatedAt: now,
      ),
    );

    // 1. Archive with path traversal
    final badArchive = Archive()
      ..addFile(
        ArchiveFile.bytes('../../evil.txt', utf8.encode('bad')),
      );
    final badZipFile =
        File('${tempDir.path}${Platform.pathSeparator}evil.hafezbackup');
    await badZipFile.writeAsBytes(ZipEncoder().encode(badArchive));

    final badRes = await sl<BackupService>().restoreFromFile(badZipFile.path);
    expect(badRes.isLeft(), isTrue);

    // 2. Archive with mismatched SHA-256
    final tamperedArchive = Archive()
      ..addFile(
        ArchiveFile.bytes(
          'manifest.json',
          utf8.encode(
            jsonEncode(<String, dynamic>{
              'formatVersion': 1,
              'appVersion': '1.0.0',
              'createdAt': now.toIso8601String(),
              'dataSha256': '0000',
              'counts': <String, int>{},
            }),
          ),
        ),
      )
      ..addFile(
        ArchiveFile.bytes('data.json', utf8.encode('{}')),
      );
    final tamperedZip =
        File('${tempDir.path}${Platform.pathSeparator}tampered.hafezbackup');
    await tamperedZip.writeAsBytes(ZipEncoder().encode(tamperedArchive));

    final tamperedRes =
        await sl<BackupService>().restoreFromFile(tamperedZip.path);
    expect(tamperedRes.isLeft(), isTrue);

    // Verify existing data untouched
    final assets =
        (await sl<AssetRepository>().getAssets()).getOrElse(() => const []);
    expect(assets.length, 1);
    expect(assets.first.id, 'keep-me');
  });

  test('GetExpenseAnalyticsUseCase calculates purchase and maintenance totals',
      () async {
    final now = DateTime(2026, 6, 15);
    await sl<AssetRepository>().saveAsset(
      AssetEntity(
        id: 'a1',
        name: 'TV',
        categoryId: DefaultCategorySeeder.electronicsId,
        purchasePrice: 20000,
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
        title: 'Power board',
        description: '',
        cost: 1200,
        maintenanceDate: now,
        createdAt: now,
      ),
    );

    final res = await sl<GetExpenseAnalyticsUseCase>().call(now: now);
    expect(res.isRight(), isTrue);
    final data = res.getOrElse(() => throw Exception());
    expect(data.totalPurchaseCost, 20000);
    expect(data.totalMaintenanceCost, 1200);
    expect(data.totalOwnershipCost, 21200);
    expect(data.byCategory.length, 1);
    expect(data.yearlyMaintenance.first.amount, 1200);
  });
}
