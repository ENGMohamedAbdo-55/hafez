import 'package:flutter_test/flutter_test.dart';
import 'package:hafez/core/utils/validators/app_validators.dart';
import 'package:hafez/features/assets/data/models/asset_model.dart';
import 'package:hafez/features/assets/domain/entities/asset_entity.dart';
import 'package:hafez/features/maintenance/domain/entities/maintenance_entity.dart';
import 'package:hafez/features/maintenance/domain/usecases/calculate_asset_ownership_usecase.dart';

void main() {
  group('CalculateAssetOwnershipUseCase', () {
    const useCase = CalculateAssetOwnershipUseCase();

    test('computes maintenance sum and total ownership cost accurately', () {
      final records = <MaintenanceEntity>[
        MaintenanceEntity(
          id: 'm1',
          assetId: 'a1',
          title: 'Filter change',
          description: '',
          cost: 250.5,
          maintenanceDate: DateTime(2026, 1, 10),
          createdAt: DateTime(2026, 1, 10),
        ),
        MaintenanceEntity(
          id: 'm2',
          assetId: 'a1',
          title: 'Free warranty inspection',
          description: '',
          cost: 0,
          maintenanceDate: DateTime(2026, 3, 10),
          createdAt: DateTime(2026, 3, 10),
        ),
        MaintenanceEntity(
          id: 'm3',
          assetId: 'a1',
          title: 'Motor repair',
          description: '',
          cost: 749.5,
          maintenanceDate: DateTime(2026, 5, 10),
          createdAt: DateTime(2026, 5, 10),
        ),
      ];

      final summary = useCase.call(
        purchasePrice: 15000,
        maintenanceRecords: records,
      );

      expect(summary.purchasePrice, 15000);
      expect(summary.totalMaintenanceCost, 1000.0);
      expect(summary.totalOwnershipCost, 16000.0);
      expect(summary.maintenanceCount, 3);
    });
  });

  group('AppValidators', () {
    test('validates non-negative numbers including Arabic-Indic digits', () {
      expect(AppValidators.validateNonNegativeNumber('0'), isNull);
      expect(AppValidators.validateNonNegativeNumber('١٥٠٠'), isNull);
      expect(AppValidators.parseLocalizedDouble('١٥٠٠٫٥'), 1500.5);
      expect(
        AppValidators.validateNonNegativeNumber('-5'),
        'validation.non_negative',
      );
      expect(
        AppValidators.validateNonNegativeNumber('abc'),
        'validation.invalid_number',
      );
    });

    test('validates warranty date ordering', () {
      expect(
        AppValidators.validateWarrantyDates(
          startDate: DateTime(2026, 5, 10),
          endDate: DateTime(2026, 5, 10),
        ),
        isNull,
      );
      expect(
        AppValidators.validateWarrantyDates(
          startDate: DateTime(2026, 5, 11),
          endDate: DateTime(2026, 5, 10),
        ),
        'validation.end_before_start',
      );
    });

    test('validates reminder inputs', () {
      final now = DateTime(2026, 6, 1, 10, 0);
      expect(
        AppValidators.validateReminderInput(
          title: '   ',
          scheduledDate: now.add(const Duration(hours: 1)),
        ),
        'validation.required',
      );
      expect(
        AppValidators.validateReminderInput(
          title: 'Clean filter',
          scheduledDate: now.subtract(const Duration(minutes: 5)),
          requireFuture: true,
          now: now,
        ),
        'validation.future_date_required',
      );
      expect(
        AppValidators.validateReminderInput(
          title: 'Clean filter',
          scheduledDate: now.add(const Duration(hours: 1)),
          requireFuture: true,
          now: now,
        ),
        isNull,
      );
    });
  });

  group('Model to Entity mapping', () {
    test('AssetModel maps cleanly to AssetEntity and JSON round-trip', () {
      final entity = AssetEntity(
        id: 'asset-1',
        name: 'Samsung Fridge',
        categoryId: 'cat_kitchen_appliances',
        brand: 'Samsung',
        model: 'RT38',
        serialNumber: 'SN123',
        purchasePrice: 22000,
        purchaseDate: DateTime(2026, 1, 5),
        condition: 'new',
        notes: 'Kitchen',
        createdAt: DateTime(2026, 1, 5),
        updatedAt: DateTime(2026, 1, 5),
      );

      final model = AssetModel.fromEntity(entity);
      final roundTrip = AssetModel.fromJson(model.toJson()).toEntity();
      expect(roundTrip, entity);
    });
  });
}
