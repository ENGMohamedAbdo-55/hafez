import '../../domain/entities/reminder_entity.dart';

/// Hive-persisted data model for a reminder.
class ReminderModel {
  const ReminderModel({
    required this.id,
    this.assetId,
    required this.title,
    required this.description,
    required this.scheduledDate,
    this.notificationId,
    required this.isCompleted,
    required this.isActive,
    required this.createdAt,
  });

  final String id;
  final String? assetId;
  final String title;
  final String description;
  final DateTime scheduledDate;
  final int? notificationId;
  final bool isCompleted;
  final bool isActive;
  final DateTime createdAt;

  ReminderEntity toEntity() {
    return ReminderEntity(
      id: id,
      assetId: assetId,
      title: title,
      description: description,
      scheduledDate: scheduledDate,
      notificationId: notificationId,
      isCompleted: isCompleted,
      isActive: isActive,
      createdAt: createdAt,
    );
  }

  factory ReminderModel.fromEntity(ReminderEntity entity) {
    return ReminderModel(
      id: entity.id,
      assetId: entity.assetId,
      title: entity.title,
      description: entity.description,
      scheduledDate: entity.scheduledDate,
      notificationId: entity.notificationId,
      isCompleted: entity.isCompleted,
      isActive: entity.isActive,
      createdAt: entity.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'assetId': assetId,
      'title': title,
      'description': description,
      'scheduledDate': scheduledDate.toIso8601String(),
      'notificationId': notificationId,
      'isCompleted': isCompleted,
      'isActive': isActive,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory ReminderModel.fromJson(Map<String, dynamic> json) {
    return ReminderModel(
      id: json['id'] as String,
      assetId: json['assetId'] as String?,
      title: json['title'] as String,
      description: json['description'] as String,
      scheduledDate: DateTime.parse(json['scheduledDate'] as String),
      notificationId: (json['notificationId'] as num?)?.toInt(),
      isCompleted: json['isCompleted'] as bool,
      isActive: json['isActive'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
