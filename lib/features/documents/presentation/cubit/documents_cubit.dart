import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/services/file_storage_service.dart';
import '../../../../core/utils/constants/app_constants.dart';
import '../../../assets/domain/entities/asset_entity.dart';
import '../../../assets/domain/repositories/asset_repository.dart';
import '../../../warranties/domain/entities/warranty_entity.dart';
import '../../../warranties/domain/repositories/warranty_repository.dart';
import '../../domain/entities/document_entity.dart';
import '../../domain/repositories/document_repository.dart';
import 'documents_state.dart';

class DocumentsCubit extends Cubit<DocumentsState> {
  DocumentsCubit({
    required this._documentRepository,
    required this._assetRepository,
    required this._warrantyRepository,
    required this._fileStorageService,
    Uuid? uuid,
  })  : _uuid = uuid ?? const Uuid(),
        super(const DocumentsState());

  final DocumentRepository _documentRepository;
  final AssetRepository _assetRepository;
  final WarrantyRepository _warrantyRepository;
  final FileStorageService _fileStorageService;
  final Uuid _uuid;

  Future<void> loadDocuments() async {
    emit(state.copyWith(status: DocumentsStatus.loading, clearError: true));

    final docsResult = await _documentRepository.getDocuments();
    final assetsResult = await _assetRepository.getAssets();
    final warrantiesResult = await _warrantyRepository.getWarranties();

    final assetsMap = <String, AssetEntity>{};
    assetsResult.fold((_) {}, (assets) {
      for (final a in assets) {
        assetsMap[a.id] = a;
      }
    });

    final warrantiesMap = <String, WarrantyEntity>{};
    warrantiesResult.fold((_) {}, (warranties) {
      for (final w in warranties) {
        warrantiesMap[w.id] = w;
      }
    });

    docsResult.fold(
      (failure) => emit(
        state.copyWith(
          status: DocumentsStatus.error,
          errorMessage: failure.message,
          assetsById: assetsMap,
          warrantiesById: warrantiesMap,
        ),
      ),
      (docs) => emit(
        state.copyWith(
          status: DocumentsStatus.loaded,
          documents: docs,
          assetsById: assetsMap,
          warrantiesById: warrantiesMap,
          clearError: true,
        ),
      ),
    );
  }

  void setSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  void setTypeFilter(String? type) {
    if (type == null) {
      emit(state.copyWith(clearTypeFilter: true));
    } else {
      emit(state.copyWith(typeFilter: type));
    }
  }

  void setAssetFilter(String? assetId) {
    if (assetId == null) {
      emit(state.copyWith(clearAssetFilter: true));
    } else {
      emit(state.copyWith(assetFilterId: assetId));
    }
  }

  Future<String?> saveDocument({
    String? existingId,
    String? assetId,
    String? warrantyId,
    required String name,
    required String type,
    required String sourceOrStoredFilePath,
    required bool isNewFile,
    String? notes,
    DateTime? existingAddedAt,
    String? previousFilePath,
  }) async {
    final ext = _fileStorageService.extractExtension(sourceOrStoredFilePath);
    if (!AppConstants.supportedDocumentExtensions.contains(ext)) {
      return 'documents.unsupported_format';
    }

    String finalPath = sourceOrStoredFilePath;
    if (isNewFile) {
      try {
        finalPath =
            await _fileStorageService.saveDocumentFile(sourceOrStoredFilePath);
      } catch (e) {
        return e.toString();
      }
    }

    final document = DocumentEntity(
      id: existingId ?? _uuid.v4(),
      assetId: assetId,
      warrantyId: warrantyId,
      name: name.trim(),
      type: type,
      filePath: finalPath,
      fileExtension: ext,
      addedAt: existingAddedAt ?? DateTime.now(),
      notes: _cleanOptional(notes),
    );

    final result = await _documentRepository.saveDocument(document);
    return result.fold(
      (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return failure.message;
      },
      (_) async {
        if (isNewFile &&
            previousFilePath != null &&
            previousFilePath != finalPath) {
          await _fileStorageService.deleteFileIfExists(previousFilePath);
        }
        await loadDocuments();
        return null;
      },
    );
  }

  Future<bool> deleteDocument(DocumentEntity document) async {
    final result = await _documentRepository.deleteDocument(document.id);
    return result.fold(
      (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return false;
      },
      (_) async {
        await _fileStorageService.deleteFileIfExists(document.filePath);
        await loadDocuments();
        return true;
      },
    );
  }

  String? _cleanOptional(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
