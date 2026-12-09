import 'package:dartz/dartz.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../entities/maintenance_entity.dart';

abstract class MaintenanceRepository {
  Future<Either<Failure, List<MaintenanceEntity>>> getMaintenanceList();
  Future<Either<Failure, MaintenanceEntity>> getMaintenanceById(String id);
  Future<Either<Failure, List<MaintenanceEntity>>> getMaintenanceByAsset(
    String assetId,
  );
  Future<Either<Failure, void>> saveMaintenance(MaintenanceEntity record);
  Future<Either<Failure, void>> deleteMaintenance(String id);
}
