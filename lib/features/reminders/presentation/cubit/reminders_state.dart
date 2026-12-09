import 'package:equatable/equatable.dart';
import '../../../assets/domain/entities/asset_entity.dart';
import '../../domain/entities/reminder_entity.dart';

enum RemindersStatus { initial, loading, loaded, error }

class RemindersState extends Equatable {
  const RemindersState({
    this.status = RemindersStatus.initial,
    this.reminders = const <ReminderEntity>[],
    this.assetsById = const <String, AssetEntity>{},
    this.errorMessage,
  });

  final RemindersStatus status;
  final List<ReminderEntity> reminders;
  final Map<String, AssetEntity> assetsById;
  final String? errorMessage;

  List<ReminderEntity> get upcomingReminders => reminders
      .where((r) => !r.isCompleted)
      .toList()
    ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));

  List<ReminderEntity> get completedReminders => reminders
      .where((r) => r.isCompleted)
      .toList()
    ..sort((a, b) => b.scheduledDate.compareTo(a.scheduledDate));

  RemindersState copyWith({
    RemindersStatus? status,
    List<ReminderEntity>? reminders,
    Map<String, AssetEntity>? assetsById,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RemindersState(
      status: status ?? this.status,
      reminders: reminders ?? this.reminders,
      assetsById: assetsById ?? this.assetsById,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        reminders,
        assetsById,
        errorMessage,
      ];
}
