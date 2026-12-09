import 'package:dartz/dartz.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../../domain/entities/app_settings_entity.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_local_datasource.dart';
import '../models/app_settings_model.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._localDataSource);

  final SettingsLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, AppSettingsEntity>> getSettings() async {
    try {
      final model = _localDataSource.getSettings();
      return Right<Failure, AppSettingsEntity>(model.toEntity());
    } catch (e) {
      return Left<Failure, AppSettingsEntity>(
        DatabaseFailure('Failed to load settings: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> saveSettings(AppSettingsEntity settings) async {
    try {
      await _localDataSource.saveSettings(AppSettingsModel.fromEntity(settings));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(
        DatabaseFailure('Failed to save settings: $e'),
      );
    }
  }
}
