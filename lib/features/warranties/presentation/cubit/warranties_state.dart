import 'package:equatable/equatable.dart';
import '../../../../core/utils/helpers/warranty_calculator.dart';
import '../../../assets/domain/entities/asset_entity.dart';
import '../../domain/entities/warranty_entity.dart';

enum WarrantiesStatus { initial, loading, loaded, error }

class WarrantiesState extends Equatable {
  const WarrantiesState({
    this.status = WarrantiesStatus.initial,
    this.warranties = const <WarrantyEntity>[],
    this.assetsById = const <String, AssetEntity>{},
    this.statusFilter,
    this.searchQuery = '',
    this.errorMessage,
  });

  final WarrantiesStatus status;
  final List<WarrantyEntity> warranties;
  final Map<String, AssetEntity> assetsById;
  final WarrantyStatus? statusFilter;
  final String searchQuery;
  final String? errorMessage;

  List<WarrantyEntity> get filteredWarranties {
    final query = searchQuery.trim().toLowerCase();
    return warranties.where((warranty) {
      if (statusFilter != null && warranty.status != statusFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final assetName =
            assetsById[warranty.assetId]?.name.toLowerCase() ?? '';
        final provider = warranty.provider?.toLowerCase() ?? '';
        final invoice = warranty.invoiceNumber?.toLowerCase() ?? '';
        if (!assetName.contains(query) &&
            !provider.contains(query) &&
            !invoice.contains(query)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  WarrantiesState copyWith({
    WarrantiesStatus? status,
    List<WarrantyEntity>? warranties,
    Map<String, AssetEntity>? assetsById,
    WarrantyStatus? statusFilter,
    bool clearStatusFilter = false,
    String? searchQuery,
    String? errorMessage,
    bool clearError = false,
  }) {
    return WarrantiesState(
      status: status ?? this.status,
      warranties: warranties ?? this.warranties,
      assetsById: assetsById ?? this.assetsById,
      statusFilter:
          clearStatusFilter ? null : (statusFilter ?? this.statusFilter),
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        warranties,
        assetsById,
        statusFilter,
        searchQuery,
        errorMessage,
      ];
}
