import '../../../../core/database/database_service.dart';
import '../models/maintenance_model.dart';

class MaintenanceLocalDataSource {
  MaintenanceLocalDataSource(this._databaseService);

  final DatabaseService _databaseService;

  List<MaintenanceModel> getAllMaintenance() {
    return _databaseService.maintenanceBox.values.toList();
  }

  MaintenanceModel? getMaintenanceById(String id) {
    return _databaseService.maintenanceBox.get(id);
  }

  List<MaintenanceModel> getMaintenanceByAsset(String assetId) {
    return _databaseService.maintenanceBox.values
        .where((m) => m.assetId == assetId)
        .toList();
  }

  bool assetExists(String assetId) {
    return _databaseService.assetsBox.containsKey(assetId);
  }

  Future<void> putMaintenance(MaintenanceModel model) async {
    await _databaseService.maintenanceBox.put(model.id, model);
  }

  Future<void> deleteMaintenance(String id) async {
    await _databaseService.maintenanceBox.delete(id);
  }
}
