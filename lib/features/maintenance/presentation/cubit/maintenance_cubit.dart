import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/notifications/notification_service.dart';
import '../../../../core/services/app_services.dart';
import '../../../assets/domain/entities/asset_entity.dart';
import '../../../assets/domain/repositories/asset_repository.dart';
import '../../domain/entities/maintenance_entity.dart';
import '../../domain/repositories/maintenance_repository.dart';
import 'maintenance_state.dart';

class MaintenanceCubit extends Cubit<MaintenanceState> {
  MaintenanceCubit({
    required this._maintenanceRepository,
    required this._assetRepository,
    required this._appServices,
    required this._notificationService,
    Uuid? uuid,
  })  : _uuid = uuid ?? const Uuid(),
        super(const MaintenanceState());

  final MaintenanceRepository _maintenanceRepository;
  final AssetRepository _assetRepository;
  final AppServices _appServices;
  final NotificationGateway _notificationService;
  final Uuid _uuid;

  Future<void> loadMaintenance() async {
    emit(state.copyWith(status: MaintenanceStatus.loading, clearError: true));

    final listResult = await _maintenanceRepository.getMaintenanceList();
    final assetsResult = await _assetRepository.getAssets();

    final assetsMap = <String, AssetEntity>{};
    assetsResult.fold((_) {}, (assets) {
      for (final a in assets) {
        assetsMap[a.id] = a;
      }
    });

    listResult.fold(
      (failure) => emit(
        state.copyWith(
          status: MaintenanceStatus.error,
          errorMessage: failure.message,
          assetsById: assetsMap,
        ),
      ),
      (records) => emit(
        state.copyWith(
          status: MaintenanceStatus.loaded,
          records: records,
          assetsById: assetsMap,
          clearError: true,
        ),
      ),
    );
  }

  void setAssetFilter(String? assetId) {
    if (assetId == null) {
      emit(state.copyWith(clearSelectedAsset: true));
    } else {
      emit(state.copyWith(selectedAssetId: assetId));
    }
  }

  void setDateRangeFilter({DateTime? startDate, DateTime? endDate}) {
    emit(
      state.copyWith(
        startDateFilter: startDate,
        clearStartDate: startDate == null,
        endDateFilter: endDate,
        clearEndDate: endDate == null,
      ),
    );
  }

  void setCostRangeFilter({double? minCost, double? maxCost}) {
    emit(
      state.copyWith(
        minCostFilter: minCost,
        clearMinCost: minCost == null,
        maxCostFilter: maxCost,
        clearMaxCost: maxCost == null,
      ),
    );
  }

  void clearFilters() {
    emit(
      state.copyWith(
        clearSelectedAsset: true,
        clearStartDate: true,
        clearEndDate: true,
        clearMinCost: true,
        clearMaxCost: true,
      ),
    );
  }

  Future<String?> saveMaintenance({
    String? existingId,
    required String assetId,
    required String title,
    required String description,
    required double cost,
    required DateTime maintenanceDate,
    String? serviceCenter,
    String? replacedParts,
    DateTime? nextMaintenanceDate,
    DateTime? existingCreatedAt,
  }) async {
    final id = existingId ?? _uuid.v4();
    final notifId = nextMaintenanceDate != null
        ? NotificationService.stableIdFromKey('mnt_$id')
        : null;

    final record = MaintenanceEntity(
      id: id,
      assetId: assetId,
      title: title.trim(),
      description: description.trim(),
      cost: cost,
      maintenanceDate: maintenanceDate,
      serviceCenter: _cleanOptional(serviceCenter),
      replacedParts: _cleanOptional(replacedParts),
      nextMaintenanceDate: nextMaintenanceDate,
      notificationId: notifId,
      createdAt: existingCreatedAt ?? DateTime.now(),
    );

    final result = await _maintenanceRepository.saveMaintenance(record);
    return result.fold(
      (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return failure.message;
      },
      (_) async {
        await _appServices.reconcileNotifications();
        await loadMaintenance();
        return null;
      },
    );
  }

  Future<bool> deleteMaintenance(MaintenanceEntity record) async {
    if (record.notificationId != null) {
      await _notificationService.cancel(record.notificationId!);
    }
    final result = await _maintenanceRepository.deleteMaintenance(record.id);
    return result.fold(
      (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return false;
      },
      (_) async {
        await loadMaintenance();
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
