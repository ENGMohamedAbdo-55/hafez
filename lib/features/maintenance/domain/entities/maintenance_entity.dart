import 'package:equatable/equatable.dart';

/// Pure domain entity representing a maintenance or repair record for an asset.
class MaintenanceEntity extends Equatable {
  const MaintenanceEntity({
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

  MaintenanceEntity copyWith({
    String? id,
    String? assetId,
    String? title,
    String? description,
    double? cost,
    DateTime? maintenanceDate,
    String? serviceCenter,
    bool clearServiceCenter = false,
    String? replacedParts,
    bool clearReplacedParts = false,
    DateTime? nextMaintenanceDate,
    bool clearNextMaintenanceDate = false,
    int? notificationId,
    bool clearNotificationId = false,
    DateTime? createdAt,
  }) {
    return MaintenanceEntity(
      id: id ?? this.id,
      assetId: assetId ?? this.assetId,
      title: title ?? this.title,
      description: description ?? this.description,
      cost: cost ?? this.cost,
      maintenanceDate: maintenanceDate ?? this.maintenanceDate,
      serviceCenter:
          clearServiceCenter ? null : (serviceCenter ?? this.serviceCenter),
      replacedParts:
          clearReplacedParts ? null : (replacedParts ?? this.replacedParts),
      nextMaintenanceDate: clearNextMaintenanceDate
          ? null
          : (nextMaintenanceDate ?? this.nextMaintenanceDate),
      notificationId:
          clearNotificationId ? null : (notificationId ?? this.notificationId),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        assetId,
        title,
        description,
        cost,
        maintenanceDate,
        serviceCenter,
        replacedParts,
        nextMaintenanceDate,
        notificationId,
        createdAt,
      ];
}
