import '../../../../core/database/database_service.dart';
import '../models/asset_model.dart';
import '../models/category_model.dart';

class AssetLocalDataSource {
  AssetLocalDataSource(this._databaseService);

  final DatabaseService _databaseService;

  List<AssetModel> getAllAssets() {
    return _databaseService.assetsBox.values.toList();
  }

  AssetModel? getAssetById(String id) {
    return _databaseService.assetsBox.get(id);
  }

  Future<void> putAsset(AssetModel model) async {
    await _databaseService.assetsBox.put(model.id, model);
  }

  Future<void> deleteAsset(String id) async {
    await _databaseService.assetsBox.delete(id);
  }

  List<CategoryModel> getAllCategories() {
    return _databaseService.categoriesBox.values.toList();
  }

  CategoryModel? getCategoryById(String id) {
    return _databaseService.categoriesBox.get(id);
  }

  Future<void> putCategory(CategoryModel model) async {
    await _databaseService.categoriesBox.put(model.id, model);
  }

  Future<void> deleteCategory(String id) async {
    await _databaseService.categoriesBox.delete(id);
  }
}
