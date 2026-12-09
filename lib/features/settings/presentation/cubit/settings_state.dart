import 'package:equatable/equatable.dart';
import '../../../../core/services/file_storage_service.dart';
import '../../domain/entities/app_settings_entity.dart';

enum SettingsStatus { initial, loading, loaded, error }

class SettingsState extends Equatable {
  const SettingsState({
    this.status = SettingsStatus.initial,
    this.settings = const AppSettingsEntity(),
    this.storageStats = const LocalStorageStats(fileCount: 0, totalBytes: 0),
    this.errorMessage,
    this.actionMessage,
  });

  final SettingsStatus status;
  final AppSettingsEntity settings;
  final LocalStorageStats storageStats;
  final String? errorMessage;
  final String? actionMessage;

  SettingsState copyWith({
    SettingsStatus? status,
    AppSettingsEntity? settings,
    LocalStorageStats? storageStats,
    String? errorMessage,
    bool clearError = false,
    String? actionMessage,
    bool clearAction = false,
  }) {
    return SettingsState(
      status: status ?? this.status,
      settings: settings ?? this.settings,
      storageStats: storageStats ?? this.storageStats,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      actionMessage: clearAction ? null : (actionMessage ?? this.actionMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        settings,
        storageStats.fileCount,
        storageStats.totalBytes,
        errorMessage,
        actionMessage,
      ];
}
