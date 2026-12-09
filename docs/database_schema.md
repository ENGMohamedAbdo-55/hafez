# Hafez (حافظ) — Hive Database Schema

## Hive Boxes
| Box Name | Value Type | Purpose |
|---|---|---|
| `assetsBox` | `AssetModel` | Household assets and appliances |
| `categoriesBox` | `CategoryModel` | Default (protected) and custom asset categories |
| `warrantiesBox` | `WarrantyModel` | Asset warranty coverage records |
| `maintenanceBox` | `MaintenanceModel` | Maintenance & repair history and costs |
| `remindersBox` | `ReminderModel` | Custom and asset-linked scheduled reminders |
| `documentsBox` | `DocumentModel` | Local invoice/warranty/manual file metadata |
| `settingsBox` | `AppSettingsModel` | Theme, locale, currency, notification, and lock flags |
| `metaBox` | `dynamic` | `schema_version` and `defaults_seeded` flags |

## TypeAdapter Registry (Stable TypeIds)
| TypeId | Model | Adapter Class |
|---|---|---|
| `1` | `AssetModel` | `AssetModelAdapter` |
| `2` | `CategoryModel` | `CategoryModelAdapter` |
| `3` | `WarrantyModel` | `WarrantyModelAdapter` |
| `4` | `MaintenanceModel` | `MaintenanceModelAdapter` |
| `5` | `ReminderModel` | `ReminderModelAdapter` |
| `6` | `DocumentModel` | `DocumentModelAdapter` |
| `7` | `AppSettingsModel` | `AppSettingsModelAdapter` |

## Relationships (ID-based)
- `AssetModel.categoryId` → `CategoryModel.id`
- `WarrantyModel.assetId` → `AssetModel.id` (MVP: at most 1 warranty per asset)
- `MaintenanceModel.assetId` → `AssetModel.id`
- `ReminderModel.assetId` → optional `AssetModel.id`
- `DocumentModel.assetId` → optional `AssetModel.id`
- `DocumentModel.warrantyId` → optional `WarrantyModel.id`

## File Storage Rule
Large binaries (asset photos, thumbnails, PDFs, scanned invoices) are **never** stored in Hive. `FileStorageService` copies files into `<appDocuments>/hafez_media/{images,documents}/` with unique UUID filenames and persists only the local path in Hive.

## Schema Versioning & Migrations
`HiveMigrationManager.migrateIfNeeded` checks `metaBox.get('schema_version')` (currently `1`) during `DatabaseService.init()` and applies forward-only migrations sequentially.
