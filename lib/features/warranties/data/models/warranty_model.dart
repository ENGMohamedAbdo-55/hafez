import '../../domain/entities/warranty_entity.dart';

/// Hive-persisted data model for a warranty record.
class WarrantyModel {
  const WarrantyModel({
    required this.id,
    required this.assetId,
    required this.startDate,
    required this.endDate,
    this.provider,
    this.invoiceNumber,
    this.notes,
    this.notificationId,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String assetId;
  final DateTime startDate;
  final DateTime endDate;
  final String? provider;
  final String? invoiceNumber;
  final String? notes;
  final int? notificationId;
  final DateTime createdAt;
  final DateTime updatedAt;

  WarrantyEntity toEntity() {
    return WarrantyEntity(
      id: id,
      assetId: assetId,
      startDate: startDate,
      endDate: endDate,
      provider: provider,
      invoiceNumber: invoiceNumber,
      notes: notes,
      notificationId: notificationId,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory WarrantyModel.fromEntity(WarrantyEntity entity) {
    return WarrantyModel(
      id: entity.id,
      assetId: entity.assetId,
      startDate: entity.startDate,
      endDate: entity.endDate,
      provider: entity.provider,
      invoiceNumber: entity.invoiceNumber,
      notes: entity.notes,
      notificationId: entity.notificationId,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'assetId': assetId,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'provider': provider,
      'invoiceNumber': invoiceNumber,
      'notes': notes,
      'notificationId': notificationId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory WarrantyModel.fromJson(Map<String, dynamic> json) {
    return WarrantyModel(
      id: json['id'] as String,
      assetId: json['assetId'] as String,
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      provider: json['provider'] as String?,
      invoiceNumber: json['invoiceNumber'] as String?,
      notes: json['notes'] as String?,
      notificationId: (json['notificationId'] as num?)?.toInt(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
