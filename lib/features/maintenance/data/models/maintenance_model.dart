import '../../domain/entities/maintenance_entity.dart';

/// Hive-persisted data model for a maintenance record.
class MaintenanceModel {
  const MaintenanceModel({
    required this.id,
    required this.assetId,
    required this.title,
    required this.description,
    required this.cost,
    required this.maintenanceDate,
    this.serviceCenter,
    this.replacedParts,
    this.nextMaintenanceDate,
    this.notificationId,
    required this.createdAt,
  });

  final String id;
  final String assetId;
  final String title;
  final String description;
  final double cost;
  final DateTime maintenanceDate;
  final String? serviceCenter;
  final String? replacedParts;
  final DateTime? nextMaintenanceDate;
  final int? notificationId;
  final DateTime createdAt;

  MaintenanceEntity toEntity() {
    return MaintenanceEntity(
      id: id,
      assetId: assetId,
      title: title,
      description: description,
      cost: cost,
      maintenanceDate: maintenanceDate,
      serviceCenter: serviceCenter,
      replacedParts: replacedParts,
      nextMaintenanceDate: nextMaintenanceDate,
      notificationId: notificationId,
      createdAt: createdAt,
    );
  }

  factory MaintenanceModel.fromEntity(MaintenanceEntity entity) {
    return MaintenanceModel(
      id: entity.id,
      assetId: entity.assetId,
      title: entity.title,
      description: entity.description,
      cost: entity.cost,
      maintenanceDate: entity.maintenanceDate,
      serviceCenter: entity.serviceCenter,
      replacedParts: entity.replacedParts,
      nextMaintenanceDate: entity.nextMaintenanceDate,
      notificationId: entity.notificationId,
      createdAt: entity.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'assetId': assetId,
      'title': title,
      'description': description,
      'cost': cost,
      'maintenanceDate': maintenanceDate.toIso8601String(),
      'serviceCenter': serviceCenter,
      'replacedParts': replacedParts,
      'nextMaintenanceDate': nextMaintenanceDate?.toIso8601String(),
      'notificationId': notificationId,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory MaintenanceModel.fromJson(Map<String, dynamic> json) {
    return MaintenanceModel(
      id: json['id'] as String,
      assetId: json['assetId'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      cost: (json['cost'] as num).toDouble(),
      maintenanceDate: DateTime.parse(json['maintenanceDate'] as String),
      serviceCenter: json['serviceCenter'] as String?,
      replacedParts: json['replacedParts'] as String?,
      nextMaintenanceDate: json['nextMaintenanceDate'] != null
          ? DateTime.parse(json['nextMaintenanceDate'] as String)
          : null,
      notificationId: (json['notificationId'] as num?)?.toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
