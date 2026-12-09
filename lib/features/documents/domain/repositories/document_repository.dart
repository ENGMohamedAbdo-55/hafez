import 'package:dartz/dartz.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../entities/document_entity.dart';

abstract class DocumentRepository {
  Future<Either<Failure, List<DocumentEntity>>> getDocuments();
  Future<Either<Failure, DocumentEntity>> getDocumentById(String id);
  Future<Either<Failure, List<DocumentEntity>>> getDocumentsByAsset(
    String assetId,
  );
  Future<Either<Failure, List<DocumentEntity>>> getDocumentsByWarranty(
    String warrantyId,
  );
  Future<Either<Failure, void>> saveDocument(DocumentEntity document);
  Future<Either<Failure, void>> deleteDocument(String id);
}
