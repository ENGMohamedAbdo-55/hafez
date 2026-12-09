import 'package:dartz/dartz.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../entities/warranty_entity.dart';

abstract class WarrantyRepository {
  Future<Either<Failure, List<WarrantyEntity>>> getWarranties();
  Future<Either<Failure, WarrantyEntity>> getWarrantyById(String id);
  Future<Either<Failure, WarrantyEntity?>> getWarrantyByAssetId(String assetId);
  Future<Either<Failure, void>> saveWarranty(WarrantyEntity warranty);
  Future<Either<Failure, void>> deleteWarranty(String id);
}
