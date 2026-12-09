import 'package:get_it/get_it.dart';
import 'package:uuid/uuid.dart';

import '../../features/assets/data/datasources/asset_local_datasource.dart';
import '../../features/assets/data/repositories/asset_repository_impl.dart';
import '../../features/assets/domain/repositories/asset_repository.dart';
import '../../features/assets/presentation/cubit/assets_cubit.dart';
import '../../features/dashboard/domain/usecases/get_dashboard_summary_usecase.dart';
import '../../features/dashboard/domain/usecases/get_expense_analytics_usecase.dart';
import '../../features/dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../features/documents/data/datasources/document_local_datasource.dart';
import '../../features/documents/data/repositories/document_repository_impl.dart';
import '../../features/documents/domain/repositories/document_repository.dart';
import '../../features/documents/presentation/cubit/documents_cubit.dart';
import '../../features/maintenance/data/datasources/maintenance_local_datasource.dart';
import '../../features/maintenance/data/repositories/maintenance_repository_impl.dart';
import '../../features/maintenance/domain/repositories/maintenance_repository.dart';
import '../../features/maintenance/domain/usecases/calculate_asset_ownership_usecase.dart';
import '../../features/maintenance/presentation/cubit/maintenance_cubit.dart';
import '../../features/reminders/data/datasources/reminder_local_datasource.dart';
import '../../features/reminders/data/repositories/reminder_repository_impl.dart';
import '../../features/reminders/domain/repositories/reminder_repository.dart';
import '../../features/reminders/presentation/cubit/reminders_cubit.dart';
import '../../features/settings/data/datasources/settings_local_datasource.dart';
import '../../features/settings/data/repositories/settings_repository_impl.dart';
import '../../features/settings/domain/repositories/settings_repository.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../../features/warranties/data/datasources/warranty_local_datasource.dart';
import '../../features/warranties/data/repositories/warranty_repository_impl.dart';
import '../../features/warranties/domain/repositories/warranty_repository.dart';
import '../../features/warranties/presentation/cubit/warranties_cubit.dart';
import '../database/database_service.dart';
import '../notifications/notification_service.dart';
import '../services/app_services.dart';
import '../services/backup_service.dart';
import '../services/entitlement_service.dart';
import '../services/file_storage_service.dart';
import '../services/home_widget_service.dart';
import '../services/pdf_report_service.dart';
import '../services/security_service.dart';

final GetIt sl = GetIt.instance;

/// Registers all core services, data sources, repositories, use cases, and Cubits.
Future<void> configureDependencies({
  String? testDatabasePath,
  String? testMediaRootPath,
  NotificationGateway? notificationGatewayOverride,
  SecurityGateway? securityGatewayOverride,
}) async {
  if (sl.isRegistered<DatabaseService>()) {
    await sl.reset();
  }

  // Core Singletons
  const uuid = Uuid();
  sl.registerSingleton<Uuid>(uuid);

  final databaseService = DatabaseService();
  await databaseService.init(testDirectoryPath: testDatabasePath);
  sl.registerSingleton<DatabaseService>(databaseService);

  final fileStorageService = FileStorageService(
    uuid: uuid,
    rootOverride: testMediaRootPath,
  );
  sl.registerSingleton<FileStorageService>(fileStorageService);

  final notificationService =
      notificationGatewayOverride ?? NotificationService();
  await notificationService.init();
  sl.registerSingleton<NotificationGateway>(notificationService);

  sl
    ..registerSingleton<SecurityGateway>(
      securityGatewayOverride ?? SecurityService(),
    )
    ..registerSingleton<EntitlementService>(const LocalEntitlementService())
    ..registerLazySingleton<PdfReportService>(() => PdfReportService());

  // Data Sources
  sl
    ..registerLazySingleton<AssetLocalDataSource>(
      () => AssetLocalDataSource(sl<DatabaseService>()),
    )
    ..registerLazySingleton<WarrantyLocalDataSource>(
      () => WarrantyLocalDataSource(sl<DatabaseService>()),
    )
    ..registerLazySingleton<MaintenanceLocalDataSource>(
      () => MaintenanceLocalDataSource(sl<DatabaseService>()),
    )
    ..registerLazySingleton<ReminderLocalDataSource>(
      () => ReminderLocalDataSource(sl<DatabaseService>()),
    )
    ..registerLazySingleton<DocumentLocalDataSource>(
      () => DocumentLocalDataSource(sl<DatabaseService>()),
    )
    ..registerLazySingleton<SettingsLocalDataSource>(
      () => SettingsLocalDataSource(sl<DatabaseService>()),
    );

  // Repositories
  sl
    ..registerLazySingleton<AssetRepository>(
      () => AssetRepositoryImpl(sl<AssetLocalDataSource>()),
    )
    ..registerLazySingleton<WarrantyRepository>(
      () => WarrantyRepositoryImpl(sl<WarrantyLocalDataSource>()),
    )
    ..registerLazySingleton<MaintenanceRepository>(
      () => MaintenanceRepositoryImpl(sl<MaintenanceLocalDataSource>()),
    )
    ..registerLazySingleton<ReminderRepository>(
      () => ReminderRepositoryImpl(sl<ReminderLocalDataSource>()),
    )
    ..registerLazySingleton<DocumentRepository>(
      () => DocumentRepositoryImpl(sl<DocumentLocalDataSource>()),
    )
    ..registerLazySingleton<SettingsRepository>(
      () => SettingsRepositoryImpl(sl<SettingsLocalDataSource>()),
    );

  // App Services Facade
  sl.registerLazySingleton<AppServices>(
    () => AppServices(
      databaseService: sl<DatabaseService>(),
      notificationService: sl<NotificationGateway>(),
      fileStorageService: sl<FileStorageService>(),
      assetRepository: sl<AssetRepository>(),
      warrantyRepository: sl<WarrantyRepository>(),
      maintenanceRepository: sl<MaintenanceRepository>(),
      reminderRepository: sl<ReminderRepository>(),
      documentRepository: sl<DocumentRepository>(),
      settingsRepository: sl<SettingsRepository>(),
    ),
  );

  sl.registerLazySingleton<BackupService>(
    () => BackupService(
      databaseService: sl<DatabaseService>(),
      fileStorageService: sl<FileStorageService>(),
      appServices: sl<AppServices>(),
    ),
  );

  // Use Cases
  sl
    ..registerLazySingleton<CalculateAssetOwnershipUseCase>(
      () => const CalculateAssetOwnershipUseCase(),
    )
    ..registerLazySingleton<GetDashboardSummaryUseCase>(
      () => GetDashboardSummaryUseCase(
        assetRepository: sl<AssetRepository>(),
        warrantyRepository: sl<WarrantyRepository>(),
        maintenanceRepository: sl<MaintenanceRepository>(),
        reminderRepository: sl<ReminderRepository>(),
      ),
    )
    ..registerLazySingleton<GetExpenseAnalyticsUseCase>(
      () => GetExpenseAnalyticsUseCase(
        assetRepository: sl<AssetRepository>(),
        maintenanceRepository: sl<MaintenanceRepository>(),
        warrantyRepository: sl<WarrantyRepository>(),
      ),
    )
    ..registerLazySingleton<HomeWidgetSyncService>(
      () => HomeWidgetSyncService(
        getDashboardSummary: sl<GetDashboardSummaryUseCase>(),
        maintenanceRepository: sl<MaintenanceRepository>(),
        fileStorageService: sl<FileStorageService>(),
      ),
    );

  // Feature Cubits
  sl
    ..registerLazySingleton<SettingsCubit>(
      () => SettingsCubit(
        settingsRepository: sl<SettingsRepository>(),
        appServices: sl<AppServices>(),
        notificationService: sl<NotificationGateway>(),
        fileStorageService: sl<FileStorageService>(),
      ),
    )
    ..registerFactory<DashboardCubit>(
      () => DashboardCubit(
        getDashboardSummary: sl<GetDashboardSummaryUseCase>(),
      ),
    )
    ..registerFactory<AssetsCubit>(
      () => AssetsCubit(
        assetRepository: sl<AssetRepository>(),
        warrantyRepository: sl<WarrantyRepository>(),
        appServices: sl<AppServices>(),
        uuid: sl<Uuid>(),
      ),
    )
    ..registerFactory<WarrantiesCubit>(
      () => WarrantiesCubit(
        warrantyRepository: sl<WarrantyRepository>(),
        assetRepository: sl<AssetRepository>(),
        appServices: sl<AppServices>(),
        notificationService: sl<NotificationGateway>(),
        uuid: sl<Uuid>(),
      ),
    )
    ..registerFactory<MaintenanceCubit>(
      () => MaintenanceCubit(
        maintenanceRepository: sl<MaintenanceRepository>(),
        assetRepository: sl<AssetRepository>(),
        appServices: sl<AppServices>(),
        notificationService: sl<NotificationGateway>(),
        uuid: sl<Uuid>(),
      ),
    )
    ..registerFactory<RemindersCubit>(
      () => RemindersCubit(
        reminderRepository: sl<ReminderRepository>(),
        assetRepository: sl<AssetRepository>(),
        appServices: sl<AppServices>(),
        notificationService: sl<NotificationGateway>(),
        uuid: sl<Uuid>(),
      ),
    )
    ..registerFactory<DocumentsCubit>(
      () => DocumentsCubit(
        documentRepository: sl<DocumentRepository>(),
        assetRepository: sl<AssetRepository>(),
        warrantyRepository: sl<WarrantyRepository>(),
        fileStorageService: sl<FileStorageService>(),
        uuid: sl<Uuid>(),
      ),
    );
}
