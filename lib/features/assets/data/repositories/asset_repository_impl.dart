import 'package:dartz/dartz.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../../domain/entities/asset_entity.dart';
import '../../domain/entities/category_entity.dart';
import '../../domain/repositories/asset_repository.dart';
import '../datasources/asset_local_datasource.dart';
import '../models/asset_model.dart';
import '../models/category_model.dart';

class AssetRepositoryImpl implements AssetRepository {
  AssetRepositoryImpl(this._localDataSource);

  final AssetLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, List<AssetEntity>>> getAssets() async {
    try {
      final models = _localDataSource.getAllAssets();
      final entities = models.map((m) => m.toEntity()).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return Right<Failure, List<AssetEntity>>(entities);
    } catch (e) {
      return Left<Failure, List<AssetEntity>>(
        DatabaseFailure('Failed to load assets: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, AssetEntity>> getAssetById(String id) async {
    try {
      final model = _localDataSource.getAssetById(id);
      if (model == null) {
        return const Left<Failure, AssetEntity>(
          NotFoundFailure('Asset not found'),
        );
      }
      return Right<Failure, AssetEntity>(model.toEntity());
    } catch (e) {
      return Left<Failure, AssetEntity>(
        DatabaseFailure('Failed to load asset: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> saveAsset(AssetEntity asset) async {
    try {
      if (asset.name.trim().isEmpty) {
        return const Left<Failure, void>(
          ValidationFailure('Asset name is required'),
        );
      }
      if (asset.purchasePrice < 0) {
        return const Left<Failure, void>(
          ValidationFailure('Purchase price cannot be negative'),
        );
      }
      final category = _localDataSource.getCategoryById(asset.categoryId);
      if (category == null) {
        return const Left<Failure, void>(
          ValidationFailure('Selected category does not exist'),
        );
      }
      await _localDataSource.putAsset(AssetModel.fromEntity(asset));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(
        DatabaseFailure('Failed to save asset: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> deleteAsset(String id) async {
    try {
      await _localDataSource.deleteAsset(id);
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(
        DatabaseFailure('Failed to delete asset: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, List<CategoryEntity>>> getCategories() async {
    try {
      final models = _localDataSource.getAllCategories();
      final entities = models.map((m) => m.toEntity()).toList()
        ..sort((a, b) {
          if (a.isDefault != b.isDefault) {
            return a.isDefault ? -1 : 1;
          }
          return a.createdAt.compareTo(b.createdAt);
        });
      return Right<Failure, List<CategoryEntity>>(entities);
    } catch (e) {
      return Left<Failure, List<CategoryEntity>>(
        DatabaseFailure('Failed to load categories: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> saveCategory(CategoryEntity category) async {
    try {
      if (category.nameEn.trim().isEmpty && category.nameAr.trim().isEmpty) {
        return const Left<Failure, void>(
          ValidationFailure('Category name is required'),
        );
      }
      await _localDataSource.putCategory(CategoryModel.fromEntity(category));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(
        DatabaseFailure('Failed to save category: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> deleteCategory(String id) async {
    try {
      final category = _localDataSource.getCategoryById(id);
      if (category == null) {
        return const Left<Failure, void>(
          NotFoundFailure('Category not found'),
        );
      }
      if (category.isDefault) {
        return const Left<Failure, void>(
          ValidationFailure('categories.cannot_delete_default'),
        );
      }
      final inUse = _localDataSource
          .getAllAssets()
          .any((asset) => asset.categoryId == id);
      if (inUse) {
        return const Left<Failure, void>(
          ValidationFailure('categories.cannot_delete_in_use'),
        );
      }
      await _localDataSource.deleteCategory(id);
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(
        DatabaseFailure('Failed to delete category: $e'),
      );
    }
  }
}
