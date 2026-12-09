import '../../../../core/database/database_service.dart';
import '../models/document_model.dart';

class DocumentLocalDataSource {
  DocumentLocalDataSource(this._databaseService);

  final DatabaseService _databaseService;

  List<DocumentModel> getAllDocuments() {
    return _databaseService.documentsBox.values.toList();
  }

  DocumentModel? getDocumentById(String id) {
    return _databaseService.documentsBox.get(id);
  }

  List<DocumentModel> getDocumentsByAsset(String assetId) {
    return _databaseService.documentsBox.values
        .where((d) => d.assetId == assetId)
        .toList();
  }

  List<DocumentModel> getDocumentsByWarranty(String warrantyId) {
    return _databaseService.documentsBox.values
        .where((d) => d.warrantyId == warrantyId)
        .toList();
  }

  Future<void> putDocument(DocumentModel model) async {
    await _databaseService.documentsBox.put(model.id, model);
  }

  Future<void> deleteDocument(String id) async {
    await _databaseService.documentsBox.delete(id);
  }
}
