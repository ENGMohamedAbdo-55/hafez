import 'package:dartz/dartz.dart';

import '../../../../core/utils/helpers/failure.dart';
import '../../domain/entities/reminder_entity.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../datasources/reminder_local_datasource.dart';
import '../models/reminder_model.dart';

class ReminderRepositoryImpl implements ReminderRepository {
  ReminderRepositoryImpl(this._localDataSource);

  final ReminderLocalDataSource _localDataSource;

  @override
  Future<Either<Failure, List<ReminderEntity>>> getReminders() async {
    try {
      final models = _localDataSource.getAllReminders();
      final entities = models.map((m) => m.toEntity()).toList()
        ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
      return Right<Failure, List<ReminderEntity>>(entities);
    } catch (e) {
      return Left<Failure, List<ReminderEntity>>(
        DatabaseFailure('Failed to load reminders: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, ReminderEntity>> getReminderById(String id) async {
    try {
      final model = _localDataSource.getReminderById(id);
      if (model == null) {
        return const Left<Failure, ReminderEntity>(
          NotFoundFailure('Reminder not found'),
        );
      }
      return Right<Failure, ReminderEntity>(model.toEntity());
    } catch (e) {
      return Left<Failure, ReminderEntity>(
        DatabaseFailure('Failed to load reminder: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> saveReminder(ReminderEntity reminder) async {
    try {
      if (reminder.title.trim().isEmpty) {
        return const Left<Failure, void>(
          ValidationFailure('Reminder title is required'),
        );
      }
      await _localDataSource.putReminder(ReminderModel.fromEntity(reminder));
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(
        DatabaseFailure('Failed to save reminder: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> deleteReminder(String id) async {
    try {
      await _localDataSource.deleteReminder(id);
      return const Right<Failure, void>(null);
    } catch (e) {
      return Left<Failure, void>(
        DatabaseFailure('Failed to delete reminder: $e'),
      );
    }
  }
}
