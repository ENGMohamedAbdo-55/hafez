# Hafez (حافظ) — Architecture Overview

## Core Principles
- **100% Offline-First**: No backend, no Firebase, no REST APIs, no cloud sync, no user accounts.
- **Hive Single Source of Truth**: All persistent domain entities and preferences are stored locally in Hive boxes.
- **Clean Feature Separation**:
  - `domain/entities/`: Pure Dart models with `Equatable` (no Flutter or Hive imports).
  - `domain/repositories/`: Abstract contracts returning `Either<Failure, T>`.
  - `domain/usecases/`: Focused domain computations (`GetDashboardSummaryUseCase`, `CalculateAssetOwnershipUseCase`, etc.).
  - `data/models/`: Hive-persisted models with explicit `toEntity()`, `fromEntity()`, `toJson()`, `fromJson()` mappers.
  - `data/datasources/`: Direct Hive box access isolated from Cubits and UI.
  - `data/repositories/`: Validation, error mapping, and data-source orchestration.
  - `presentation/cubit/`: State management using `flutter_bloc` (`Cubit`) and immutable `Equatable` states.
  - `presentation/pages/` & `widgets/`: Responsive Material 3 UI with RTL Arabic & LTR English support.

## Main Folder Structure
```text
lib/
├── core/
│   ├── di/injection_container.dart
│   ├── database/
│   │   ├── database_service.dart
│   │   └── hive/
│   │       ├── adapters/
│   │       ├── default_category_seeder.dart
│   │       ├── hive_migration_manager.dart
│   │       └── hive_registry.dart
│   ├── notifications/notification_service.dart
│   ├── services/
│   │   ├── app_router.dart
│   │   ├── app_services.dart
│   │   ├── app_theme.dart
│   │   └── file_storage_service.dart
│   └── utils/
│       ├── constants/
│       ├── extensions/
│       ├── helpers/
│       ├── validators/
│       └── widgets/
├── features/
│   ├── dashboard/
│   ├── assets/
│   ├── warranties/
│   ├── maintenance/
│   ├── reminders/
│   ├── documents/
│   └── settings/
└── main.dart
```

## Dependency Injection (`get_it`)
All services, data sources, repositories, use cases, and Cubits are wired in `lib/core/di/injection_container.dart`. `DatabaseService` is initialized before registering boxes or launching UI.

## Navigation (`go_router`)
Uses `StatefulShellRoute.indexedStack` for the four primary tabs (`Dashboard`, `Assets`, `Reminders`, `Settings`) and root-navigator push routes for detail, form, warranty, maintenance, category, document, analytics, and backup screens.
