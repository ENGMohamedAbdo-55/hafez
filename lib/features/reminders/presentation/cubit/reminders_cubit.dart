import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/notifications/notification_service.dart';
import '../../../../core/services/app_services.dart';
import '../../../assets/domain/entities/asset_entity.dart';
import '../../../assets/domain/repositories/asset_repository.dart';
import '../../domain/entities/reminder_entity.dart';
import '../../domain/repositories/reminder_repository.dart';
import 'reminders_state.dart';

class RemindersCubit extends Cubit<RemindersState> {
  RemindersCubit({
    required this._reminderRepository,
    required this._assetRepository,
    required this._appServices,
    required this._notificationService,
    Uuid? uuid,
  })  : _uuid = uuid ?? const Uuid(),
        super(const RemindersState());

  final ReminderRepository _reminderRepository;
  final AssetRepository _assetRepository;
  final AppServices _appServices;
  final NotificationGateway _notificationService;
  final Uuid _uuid;

  Future<void> loadReminders() async {
    emit(state.copyWith(status: RemindersStatus.loading, clearError: true));

    final remindersResult = await _reminderRepository.getReminders();
    final assetsResult = await _assetRepository.getAssets();

    final assetsMap = <String, AssetEntity>{};
    assetsResult.fold((_) {}, (assets) {
      for (final a in assets) {
        assetsMap[a.id] = a;
      }
    });

    remindersResult.fold(
      (failure) => emit(
        state.copyWith(
          status: RemindersStatus.error,
          errorMessage: failure.message,
          assetsById: assetsMap,
        ),
      ),
      (reminders) => emit(
        state.copyWith(
          status: RemindersStatus.loaded,
          reminders: reminders,
          assetsById: assetsMap,
          clearError: true,
        ),
      ),
    );
  }

  Future<String?> saveReminder({
    String? existingId,
    String? assetId,
    required String title,
    required String description,
    required DateTime scheduledDate,
    bool isActive = true,
    bool isCompleted = false,
    DateTime? existingCreatedAt,
  }) async {
    final id = existingId ?? _uuid.v4();
    final notifId = NotificationService.stableIdFromKey('rem_$id');

    final reminder = ReminderEntity(
      id: id,
      assetId: assetId,
      title: title.trim(),
      description: description.trim(),
      scheduledDate: scheduledDate,
      notificationId: notifId,
      isCompleted: isCompleted,
      isActive: isActive,
      createdAt: existingCreatedAt ?? DateTime.now(),
    );

    final result = await _reminderRepository.saveReminder(reminder);
    return result.fold(
      (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return failure.message;
      },
      (_) async {
        await _appServices.reconcileNotifications();
        await loadReminders();
        return null;
      },
    );
  }

  Future<void> toggleCompleted(ReminderEntity reminder) async {
    final updated = reminder.copyWith(isCompleted: !reminder.isCompleted);
    final result = await _reminderRepository.saveReminder(updated);
    await result.fold(
      (failure) async => emit(state.copyWith(errorMessage: failure.message)),
      (_) async {
        if (updated.isCompleted && updated.notificationId != null) {
          await _notificationService.cancel(updated.notificationId!);
        } else {
          await _appServices.reconcileNotifications();
        }
        await loadReminders();
      },
    );
  }

  Future<void> toggleActive(ReminderEntity reminder) async {
    final updated = reminder.copyWith(isActive: !reminder.isActive);
    final result = await _reminderRepository.saveReminder(updated);
    await result.fold(
      (failure) async => emit(state.copyWith(errorMessage: failure.message)),
      (_) async {
        if (!updated.isActive && updated.notificationId != null) {
          await _notificationService.cancel(updated.notificationId!);
        } else {
          await _appServices.reconcileNotifications();
        }
        await loadReminders();
      },
    );
  }

  Future<bool> deleteReminder(ReminderEntity reminder) async {
    if (reminder.notificationId != null) {
      await _notificationService.cancel(reminder.notificationId!);
    }
    final result = await _reminderRepository.deleteReminder(reminder.id);
    return result.fold(
      (failure) {
        emit(state.copyWith(errorMessage: failure.message));
        return false;
      },
      (_) async {
        await loadReminders();
        return true;
      },
    );
  }
}
