# Hafez (حافظ) — Business Logic & Data Integrity

## 1. Warranty Status Calculation
Implemented centrally in `WarrantyCalculator` (`lib/core/utils/helpers/warranty_calculator.dart`):
- Comparison uses **date-only** boundaries (`DateTime(year, month, day)`) to eliminate time-of-day and timezone boundary drift.
- `remainingDays = expiryDateOnly.difference(todayDateOnly).inDays`:
  - `remainingDays < 0` → `WarrantyStatus.expired`
  - `0 <= remainingDays <= 30` → `WarrantyStatus.expiringSoon`
  - `remainingDays > 30` → `WarrantyStatus.active`
- Calculated status is never persisted statically in Hive.

## 2. Maintenance & Ownership Cost
Implemented in `CalculateAssetOwnershipUseCase`:
- `Total Maintenance Cost = sum(record.cost for record in assetMaintenanceRecords)`
- `Total Ownership Cost = asset.purchasePrice + Total Maintenance Cost`
- Zero-cost (`0.0`) maintenance records are allowed; negative values are rejected.

## 3. Safe Cascading Asset Deletion
Implemented in `AppServices.deleteAssetSafely(assetId)`:
1. Cancels and removes linked warranty record.
2. Cancels and removes all linked maintenance records.
3. Cancels and removes all linked reminders.
4. Deletes linked document records and removes their local files.
5. Removes asset image and thumbnail files.
6. Removes the asset record itself.

## 4. Category Protection
- The 5 seeded default categories (`Home Appliances`, `Electronics`, `Furniture`, `Kitchen Appliances`, `Other`) have `isDefault = true` and cannot be deleted.
- Custom categories referenced by existing assets cannot be deleted until those assets are reassigned.

## 5. Warranty Uniqueness (MVP)
`WarrantyRepositoryImpl.saveWarranty` validates that `endDate >= startDate`, that the referenced `assetId` exists, and that no other warranty record already exists for the same `assetId`.
