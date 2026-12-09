import 'package:dartz/dartz.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../entities/reminder_entity.dart';

abstract class ReminderRepository {
  Future<Either<Failure, List<ReminderEntity>>> getReminders();
  Future<Either<Failure, ReminderEntity>> getReminderById(String id);
  Future<Either<Failure, void>> saveReminder(ReminderEntity reminder);
  Future<Either<Failure, void>> deleteReminder(String id);
}
