import '../../../../core/database/database_service.dart';
import '../models/warranty_model.dart';

class WarrantyLocalDataSource {
  WarrantyLocalDataSource(this._databaseService);

  final DatabaseService _databaseService;

  List<WarrantyModel> getAllWarranties() {
    return _databaseService.warrantiesBox.values.toList();
  }

  WarrantyModel? getWarrantyById(String id) {
    return _databaseService.warrantiesBox.get(id);
  }

  WarrantyModel? getWarrantyByAssetId(String assetId) {
    for (final warranty in _databaseService.warrantiesBox.values) {
      if (warranty.assetId == assetId) {
        return warranty;
      }
    }
    return null;
  }

  bool assetExists(String assetId) {
    return _databaseService.assetsBox.containsKey(assetId);
  }

  Future<void> putWarranty(WarrantyModel model) async {
    await _databaseService.warrantiesBox.put(model.id, model);
  }

  Future<void> deleteWarranty(String id) async {
    await _databaseService.warrantiesBox.delete(id);
  }
}
