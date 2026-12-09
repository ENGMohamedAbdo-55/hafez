import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/notifications/notification_service.dart';
import '../../../../core/services/app_services.dart';
import '../../../../core/utils/helpers/warranty_calculator.dart';
import '../../../assets/domain/entities/asset_entity.dart';
import '../../../assets/domain/repositories/asset_repository.dart';
import '../../domain/entities/warranty_entity.dart';
import '../../domain/repositories/warranty_repository.dart';
import 'warranties_state.dart';

class WarrantiesCubit extends Cubit<WarrantiesState> {
  WarrantiesCubit({
    required this._warrantyRepository,
    required this._assetRepository,
    required this._appServices,
    required this._notificationService,
    Uuid? uuid,
  })  : _uuid = uuid ?? const Uuid(),
        super(const WarrantiesState());

  final WarrantyRepository _warrantyRepository;
  final AssetRepository _assetRepository;
  final AppServices _appServices;
  final NotificationGateway _notificationService;
  final Uuid _uuid;

  Future<void> loadWarranties() async {
    emit(state.copyWith(status: WarrantiesStatus.loading, clearError: true));

    final warrantiesResult = await _warrantyRepository.getWarranties();
    final assetsResult = await _assetRepository.getAssets();

    final assetsMap = <String, AssetEntity>{};
    assetsResult.fold((_) {}, (assets) {
      for (final a in assets) {
        assetsMap[a.id] = a;
      }
    });

    warrantiesResult.fold(
      (failure) => emit(
        state.copyWith(
          status: WarrantiesStatus.error,
          errorMessage: failure.message,
          assetsById: assetsMap,
        ),
      ),
      (warranties) => emit(
        state.copyWith(
          status: WarrantiesStatus.loaded,
          warranties: warranties,
          assetsById: assetsMap,
          clearError: true,
        ),
      ),
    );
  }

  void setStatusFilter(WarrantyStatus? status) {
    if (status == null) {
      emit(state.copyWith(clearStatusFilter: true));
    } else {
      emit(state.copyWith(statusFilter: status));
    }
  }

  void setSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  Future<String?> saveWarranty({
    String? existingId,
    required String assetId,
    required DateTime startDate,
    required DateTime endDate,
    String? provider,
    String? invoiceNumber,
    String? notes,
    DateTime? existingCreatedAt,
  }) async {
    final id = existingId ?? _uuid.v4();
    final now = DateTime.now();
    final notifId = NotificationService.stableIdFromKey('war_$id');

    final warranty = WarrantyEntity(
      id: id,
      assetId: assetId,
      startDate: startDate,
      endDate: endDate,
      provider: _cleanOptional(provider),
      invoiceNumber: _cleanOptional(invoiceNumber),
      notes: _cleanOptional(notes),
      notificationId: notifId,
      createdAt: existingCreatedAt ?? now,
      updatedAt: now,
    );

    final result = await _warrantyRepository.saveWarranty(warranty);
    return result.fold(
      (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return failure.message;
      },
      (_) async {
        await _appServices.reconcileNotifications();
        await loadWarranties();
        return null;
      },
    );
  }

  Future<bool> deleteWarranty(WarrantyEntity warranty) async {
    if (warranty.notificationId != null) {
      await _notificationService.cancel(warranty.notificationId!);
    }
    final result = await _warrantyRepository.deleteWarranty(warranty.id);
    return result.fold(
      (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return false;
      },
      (_) async {
        await loadWarranties();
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
