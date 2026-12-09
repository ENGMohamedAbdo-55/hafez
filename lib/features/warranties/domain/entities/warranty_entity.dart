import 'package:equatable/equatable.dart';
import '../../../../core/utils/helpers/warranty_calculator.dart';

/// Pure domain entity for an asset's warranty record.
///
/// [status] and [remainingDays] are computed dynamically from [endDate].
class WarrantyEntity extends Equatable {
  const WarrantyEntity({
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

  WarrantyStatus get status => WarrantyCalculator.calculateStatus(endDate);

  int get remainingDays => WarrantyCalculator.remainingDays(endDate);

  WarrantyEntity copyWith({
    String? id,
    String? assetId,
    DateTime? startDate,
    DateTime? endDate,
    String? provider,
    bool clearProvider = false,
    String? invoiceNumber,
    bool clearInvoiceNumber = false,
    String? notes,
    bool clearNotes = false,
    int? notificationId,
    bool clearNotificationId = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return WarrantyEntity(
      id: id ?? this.id,
      assetId: assetId ?? this.assetId,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      provider: clearProvider ? null : (provider ?? this.provider),
      invoiceNumber:
          clearInvoiceNumber ? null : (invoiceNumber ?? this.invoiceNumber),
      notes: clearNotes ? null : (notes ?? this.notes),
      notificationId:
          clearNotificationId ? null : (notificationId ?? this.notificationId),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        assetId,
        startDate,
        endDate,
        provider,
        invoiceNumber,
        notes,
        notificationId,
        createdAt,
        updatedAt,
      ];
}
