import 'package:equatable/equatable.dart';

/// Pure domain entity representing a scheduled reminder linked optionally to an asset.
class ReminderEntity extends Equatable {
  const ReminderEntity({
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

  bool get isOverdue =>
      !isCompleted && scheduledDate.isBefore(DateTime.now());

  ReminderEntity copyWith({
    String? id,
    String? assetId,
    bool clearAssetId = false,
    String? title,
    String? description,
    DateTime? scheduledDate,
    int? notificationId,
    bool clearNotificationId = false,
    bool? isCompleted,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return ReminderEntity(
      id: id ?? this.id,
      assetId: clearAssetId ? null : (assetId ?? this.assetId),
      title: title ?? this.title,
      description: description ?? this.description,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      notificationId:
          clearNotificationId ? null : (notificationId ?? this.notificationId),
      isCompleted: isCompleted ?? this.isCompleted,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        assetId,
        title,
        description,
        scheduledDate,
        notificationId,
        isCompleted,
        isActive,
        createdAt,
      ];
}
