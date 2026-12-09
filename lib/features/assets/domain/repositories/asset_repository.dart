import 'package:dartz/dartz.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../entities/asset_entity.dart';
import '../entities/category_entity.dart';

abstract class AssetRepository {
  Future<Either<Failure, List<AssetEntity>>> getAssets();
  Future<Either<Failure, AssetEntity>> getAssetById(String id);
  Future<Either<Failure, void>> saveAsset(AssetEntity asset);
  Future<Either<Failure, void>> deleteAsset(String id);

  Future<Either<Failure, List<CategoryEntity>>> getCategories();
  Future<Either<Failure, void>> saveCategory(CategoryEntity category);
  Future<Either<Failure, void>> deleteCategory(String id);
}
