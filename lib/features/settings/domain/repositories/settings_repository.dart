import 'package:dartz/dartz.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../entities/app_settings_entity.dart';

abstract class SettingsRepository {
  Future<Either<Failure, AppSettingsEntity>> getSettings();
  Future<Either<Failure, void>> saveSettings(AppSettingsEntity settings);
}
