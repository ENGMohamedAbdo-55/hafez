import 'package:equatable/equatable.dart';
import '../../../assets/domain/entities/asset_entity.dart';
import '../../../warranties/domain/entities/warranty_entity.dart';
import '../../domain/entities/document_entity.dart';

enum DocumentsStatus { initial, loading, loaded, error }

class DocumentsState extends Equatable {
  const DocumentsState({
    this.status = DocumentsStatus.initial,
    this.documents = const <DocumentEntity>[],
    this.assetsById = const <String, AssetEntity>{},
    this.warrantiesById = const <String, WarrantyEntity>{},
    this.searchQuery = '',
    this.typeFilter,
    this.assetFilterId,
    this.errorMessage,
  });

  final DocumentsStatus status;
  final List<DocumentEntity> documents;
  final Map<String, AssetEntity> assetsById;
  final Map<String, WarrantyEntity> warrantiesById;
  final String searchQuery;
  final String? typeFilter;
  final String? assetFilterId;
  final String? errorMessage;

  List<DocumentEntity> get filteredDocuments {
    final q = searchQuery.trim().toLowerCase();
    return documents.where((doc) {
      if (typeFilter != null && doc.type != typeFilter) return false;
      if (assetFilterId != null && doc.assetId != assetFilterId) return false;
      if (q.isNotEmpty) {
        final nameMatch = doc.name.toLowerCase().contains(q);
        final assetName =
            doc.assetId != null ? (assetsById[doc.assetId!]?.name ?? '') : '';
        final assetMatch = assetName.toLowerCase().contains(q);
        final notesMatch = doc.notes?.toLowerCase().contains(q) ?? false;
        if (!nameMatch && !assetMatch && !notesMatch) return false;
      }
      return true;
    }).toList();
  }

  DocumentsState copyWith({
    DocumentsStatus? status,
    List<DocumentEntity>? documents,
    Map<String, AssetEntity>? assetsById,
    Map<String, WarrantyEntity>? warrantiesById,
    String? searchQuery,
    String? typeFilter,
    bool clearTypeFilter = false,
    String? assetFilterId,
    bool clearAssetFilter = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DocumentsState(
      status: status ?? this.status,
      documents: documents ?? this.documents,
      assetsById: assetsById ?? this.assetsById,
      warrantiesById: warrantiesById ?? this.warrantiesById,
      searchQuery: searchQuery ?? this.searchQuery,
      typeFilter: clearTypeFilter ? null : (typeFilter ?? this.typeFilter),
      assetFilterId:
          clearAssetFilter ? null : (assetFilterId ?? this.assetFilterId),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        documents,
        assetsById,
        warrantiesById,
        searchQuery,
        typeFilter,
        assetFilterId,
        errorMessage,
      ];
}
