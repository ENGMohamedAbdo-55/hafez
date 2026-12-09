import 'package:dartz/dartz.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../../domain/entities/document_entity.dart';
import '../../domain/repositories/document_repository.dart';
import '../datasources/document_local_datasource.dart';
import '../models/document_model.dart';

class DocumentRepositoryImpl implements DocumentRepository {
  DocumentRepositoryImpl(this._localDataSource);

  final DocumentLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, List<DocumentEntity>>> getDocuments() async {
    try {
      final models = _localDataSource.getAllDocuments();
      final entities = models.map((m) => m.toEntity()).toList()
        ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
      return Right<Failure, List<DocumentEntity>>(entities);
    } catch (e) {
      return Left<Failure, List<DocumentEntity>>(
        DatabaseFailure('Failed to load documents: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, DocumentEntity>> getDocumentById(String id) async {
    try {
      final model = _localDataSource.getDocumentById(id);
      if (model == null) {
        return const Left<Failure, DocumentEntity>(
          NotFoundFailure('Document not found'),
        );
      }
      return Right<Failure, DocumentEntity>(model.toEntity());
    } catch (e) {
      return Left<Failure, DocumentEntity>(
        DatabaseFailure('Failed to load document: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, List<DocumentEntity>>> getDocumentsByAsset(
    String assetId,
  ) async {
    try {
      final models = _localDataSource.getDocumentsByAsset(assetId);
      final entities = models.map((m) => m.toEntity()).toList()
        ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
      return Right<Failure, List<DocumentEntity>>(entities);
    } catch (e) {
      return Left<Failure, List<DocumentEntity>>(
        DatabaseFailure('Failed to load asset documents: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, List<DocumentEntity>>> getDocumentsByWarranty(
    String warrantyId,
  ) async {
    try {
      final models = _localDataSource.getDocumentsByWarranty(warrantyId);
      final entities = models.map((m) => m.toEntity()).toList()
        ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
      return Right<Failure, List<DocumentEntity>>(entities);
    } catch (e) {
      return Left<Failure, List<DocumentEntity>>(
        DatabaseFailure('Failed to load warranty documents: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> saveDocument(DocumentEntity document) async {
    try {
      if (document.name.trim().isEmpty) {
        return const Left<Failure, void>(
          ValidationFailure('Document name is required'),
        );
      }
      await _localDataSource.putDocument(DocumentModel.fromEntity(document));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(
        DatabaseFailure('Failed to save document: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> deleteDocument(String id) async {
    try {
      await _localDataSource.deleteDocument(id);
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(
        DatabaseFailure('Failed to delete document: $e'),
      );
    }
  }
}
