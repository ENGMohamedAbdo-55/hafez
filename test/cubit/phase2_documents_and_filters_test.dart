import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hafez/core/database/database_service.dart';
import 'package:hafez/core/database/hive/default_category_seeder.dart';
import 'package:hafez/core/di/injection_container.dart';
import 'package:hafez/features/assets/presentation/cubit/assets_cubit.dart';
import 'package:hafez/features/assets/presentation/cubit/assets_state.dart';
import 'package:hafez/features/documents/presentation/cubit/documents_cubit.dart';

import '../helpers/fake_notification_gateway.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hafez_p2_cubit_');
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

  test('DocumentsCubit saves, filters, rejects unsupported files, and deletes',
      () async {
    final docsCubit = sl<DocumentsCubit>();
    await docsCubit.loadDocuments();

    final badFile = File('${tempDir.path}${Platform.pathSeparator}virus.exe');
    await badFile.writeAsString('exe');
    final badErr = await docsCubit.saveDocument(
      name: 'Bad',
      type: 'other',
      sourceOrStoredFilePath: badFile.path,
      isNewFile: true,
    );
    expect(badErr, 'documents.unsupported_format');

    final goodFile = File('${tempDir.path}${Platform.pathSeparator}manual.pdf');
    await goodFile.writeAsString('pdf');
    final okErr = await docsCubit.saveDocument(
      name: 'User Manual',
      type: 'user_manual',
      sourceOrStoredFilePath: goodFile.path,
      isNewFile: true,
    );
    expect(okErr, isNull);
    expect(docsCubit.state.documents.length, 1);

    final storedPath = docsCubit.state.documents.first.filePath;
    expect(File(storedPath).existsSync(), isTrue);

    docsCubit.setTypeFilter('purchase_invoice');
    expect(docsCubit.state.filteredDocuments, isEmpty);

    docsCubit.setTypeFilter('user_manual');
    expect(docsCubit.state.filteredDocuments.length, 1);

    final deleted =
        await docsCubit.deleteDocument(docsCubit.state.documents.first);
    expect(deleted, isTrue);
    expect(docsCubit.state.documents, isEmpty);
    expect(File(storedPath).existsSync(), isFalse);
  });

  test('AssetsCubit supports advanced price/condition filtering and sorting',
      () async {
    final cubit = sl<AssetsCubit>();
    await cubit.loadAssets();

    await cubit.saveAsset(
      name: 'Toaster',
      categoryId: DefaultCategorySeeder.kitchenAppliancesId,
      purchasePrice: 1200,
      purchaseDate: DateTime(2026, 1, 1),
      condition: 'good',
    );
    await cubit.saveAsset(
      name: 'MacBook',
      categoryId: DefaultCategorySeeder.electronicsId,
      purchasePrice: 65000,
      purchaseDate: DateTime(2026, 5, 1),
      condition: 'new',
    );

    cubit.setSortOption(AssetSortOption.priceHigh);
    expect(cubit.state.filteredAssets.first.name, 'MacBook');

    cubit.setFilters(minPrice: 10000, condition: 'new');
    expect(cubit.state.filteredAssets.length, 1);
    expect(cubit.state.filteredAssets.first.name, 'MacBook');
  });
}
