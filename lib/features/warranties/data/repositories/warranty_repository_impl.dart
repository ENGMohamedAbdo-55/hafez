import 'package:dartz/dartz.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../../../../core/utils/validators/app_validators.dart';
import '../../domain/entities/warranty_entity.dart';
import '../../domain/repositories/warranty_repository.dart';
import '../datasources/warranty_local_datasource.dart';
import '../models/warranty_model.dart';

class WarrantyRepositoryImpl implements WarrantyRepository {
  WarrantyRepositoryImpl(this._localDataSource);

  final WarrantyLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, List<WarrantyEntity>>> getWarranties() async {
    try {
      final models = _localDataSource.getAllWarranties();
      final entities = models.map((m) => m.toEntity()).toList()
        ..sort((a, b) => a.endDate.compareTo(b.endDate));
      return Right<Failure, List<WarrantyEntity>>(entities);
    } catch (e) {
      return Left<Failure, List<WarrantyEntity>>(
        DatabaseFailure('Failed to load warranties: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, WarrantyEntity>> getWarrantyById(String id) async {
    try {
      final model = _localDataSource.getWarrantyById(id);
      if (model == null) {
        return const Left<Failure, WarrantyEntity>(
          NotFoundFailure('Warranty not found'),
        );
      }
      return Right<Failure, WarrantyEntity>(model.toEntity());
    } catch (e) {
      return Left<Failure, WarrantyEntity>(
        DatabaseFailure('Failed to load warranty: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, WarrantyEntity?>> getWarrantyByAssetId(
    String assetId,
  ) async {
    try {
      final model = _localDataSource.getWarrantyByAssetId(assetId);
      return Right<Failure, WarrantyEntity?>(model?.toEntity());
    } catch (e) {
      return Left<Failure, WarrantyEntity?>(
        DatabaseFailure('Failed to load asset warranty: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> saveWarranty(WarrantyEntity warranty) async {
    try {
      if (!_localDataSource.assetExists(warranty.assetId)) {
        return const Left<Failure, void>(
          ValidationFailure('Referenced asset does not exist'),
        );
      }
      final dateError = AppValidators.validateWarrantyDates(
        startDate: warranty.startDate,
        endDate: warranty.endDate,
      );
      if (dateError != null) {
        return Left<Failure, void>(ValidationFailure(dateError));
      }
      final existing = _localDataSource.getWarrantyByAssetId(warranty.assetId);
      if (existing != null && existing.id != warranty.id) {
        return const Left<Failure, void>(
          ValidationFailure('warranties.already_has_warranty'),
        );
      }
      await _localDataSource.putWarranty(WarrantyModel.fromEntity(warranty));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(
        DatabaseFailure('Failed to save warranty: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> deleteWarranty(String id) async {
    try {
      await _localDataSource.deleteWarranty(id);
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(
        DatabaseFailure('Failed to delete warranty: $e'),
      );
    }
  }
}
