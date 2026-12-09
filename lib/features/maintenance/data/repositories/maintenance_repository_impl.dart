import 'package:dartz/dartz.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../../domain/entities/maintenance_entity.dart';
import '../../domain/repositories/maintenance_repository.dart';
import '../datasources/maintenance_local_datasource.dart';
import '../models/maintenance_model.dart';

class MaintenanceRepositoryImpl implements MaintenanceRepository {
  MaintenanceRepositoryImpl(this._localDataSource);

  final MaintenanceLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, List<MaintenanceEntity>>> getMaintenanceList() async {
    try {
      final models = _localDataSource.getAllMaintenance();
      final entities = models.map((m) => m.toEntity()).toList()
        ..sort((a, b) => b.maintenanceDate.compareTo(a.maintenanceDate));
      return Right<Failure, List<MaintenanceEntity>>(entities);
    } catch (e) {
      return Left<Failure, List<MaintenanceEntity>>(
        DatabaseFailure('Failed to load maintenance records: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, MaintenanceEntity>> getMaintenanceById(
    String id,
  ) async {
    try {
      final model = _localDataSource.getMaintenanceById(id);
      if (model == null) {
        return const Left<Failure, MaintenanceEntity>(
          NotFoundFailure('Maintenance record not found'),
        );
      }
      return Right<Failure, MaintenanceEntity>(model.toEntity());
    } catch (e) {
      return Left<Failure, MaintenanceEntity>(
        DatabaseFailure('Failed to load maintenance record: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, List<MaintenanceEntity>>> getMaintenanceByAsset(
    String assetId,
  ) async {
    try {
      final models = _localDataSource.getMaintenanceByAsset(assetId);
      final entities = models.map((m) => m.toEntity()).toList()
        ..sort((a, b) => b.maintenanceDate.compareTo(a.maintenanceDate));
      return Right<Failure, List<MaintenanceEntity>>(entities);
    } catch (e) {
      return Left<Failure, List<MaintenanceEntity>>(
        DatabaseFailure('Failed to load asset maintenance: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> saveMaintenance(
    MaintenanceEntity record,
  ) async {
    try {
      if (!_localDataSource.assetExists(record.assetId)) {
        return const Left<Failure, void>(
          ValidationFailure('Referenced asset does not exist'),
        );
      }
      if (record.title.trim().isEmpty) {
        return const Left<Failure, void>(
          ValidationFailure('Maintenance title is required'),
        );
      }
      if (record.cost < 0) {
        return const Left<Failure, void>(
          ValidationFailure('validation.non_negative'),
        );
      }
      await _localDataSource.putMaintenance(MaintenanceModel.fromEntity(record));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(
        DatabaseFailure('Failed to save maintenance record: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> deleteMaintenance(String id) async {
    try {
      await _localDataSource.deleteMaintenance(id);
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(
        DatabaseFailure('Failed to delete maintenance record: $e'),
      );
    }
  }
}
