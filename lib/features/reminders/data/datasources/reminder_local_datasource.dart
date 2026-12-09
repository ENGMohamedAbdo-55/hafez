import '../../../../core/database/database_service.dart';
import '../models/reminder_model.dart';

class ReminderLocalDataSource {
  ReminderLocalDataSource(this._databaseService);

  final DatabaseService _databaseService;

  List<ReminderModel> getAllReminders() {
    return _databaseService.remindersBox.values.toList();
  }

  ReminderModel? getReminderById(String id) {
    return _databaseService.remindersBox.get(id);
  }

  Future<void> putReminder(ReminderModel model) async {
    await _databaseService.remindersBox.put(model.id, model);
  }

  Future<void> deleteReminder(String id) async {
    await _databaseService.remindersBox.delete(id);
  }
}
