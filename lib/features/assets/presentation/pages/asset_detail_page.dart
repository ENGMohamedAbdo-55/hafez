import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/services/pdf_report_service.dart';
import '../../../../core/utils/constants/app_colors.dart';
import '../../../../core/utils/constants/app_constants.dart';
import '../../../../core/utils/constants/route_constants.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/helpers/currency_formatter.dart';
import '../../../../core/utils/helpers/date_formatter.dart';
import '../../../../core/utils/helpers/warranty_calculator.dart';
import '../../../../core/utils/widgets/app_card.dart';
import '../../../../core/utils/widgets/category_icon_helper.dart';
import '../../../../core/utils/widgets/confirm_dialog.dart';
import '../../../../core/utils/widgets/section_header.dart';
import '../../../../core/utils/widgets/status_badge.dart';
import '../../../dashboard/presentation/pages/reports_page.dart';
import '../../../documents/presentation/cubit/documents_cubit.dart';
import '../../../documents/presentation/pages/document_viewer_page.dart';
import '../../../maintenance/domain/usecases/calculate_asset_ownership_usecase.dart';
import '../../../maintenance/presentation/cubit/maintenance_cubit.dart';
import '../../../reminders/presentation/cubit/reminders_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../warranties/presentation/cubit/warranties_cubit.dart';
import '../../domain/entities/asset_entity.dart';
import '../cubit/assets_cubit.dart';

class AssetDetailPage extends StatelessWidget {
  const AssetDetailPage({super.key, required this.assetId});

  final String assetId;

  @override
  Widget build(BuildContext context) {
    final assetsState = context.watch<AssetsCubit>().state;
    final warrantiesState = context.watch<WarrantiesCubit>().state;
    final maintenanceState = context.watch<MaintenanceCubit>().state;
    final remindersState = context.watch<RemindersCubit>().state;
    final documentsState = context.watch<DocumentsCubit>().state;
    final settings = context.watch<SettingsCubit>().state.settings;
    final locale = context.localeCode;
    final theme = Theme.of(context);

    AssetEntity? asset;
    for (final item in assetsState.assets) {
      if (item.id == assetId) {
        asset = item;
        break;
      }
    }

    if (asset == null) {
      return Scaffold(
        appBar: AppBar(title: Text('assets.details_title'.tr())),
        body: Center(child: Text('common.no_data'.tr())),
      );
    }

    final currentAsset = asset;
    final category = assetsState.categoriesById[currentAsset.categoryId];
    final linkedWarranty = warrantiesState.warranties
        .where((w) => w.assetId == currentAsset.id)
        .firstOrNull;
    final linkedMaintenance = maintenanceState.records
        .where((m) => m.assetId == currentAsset.id)
        .toList();
    final linkedReminders = remindersState.reminders
        .where((r) => r.assetId == currentAsset.id)
        .toList();
    final linkedDocuments = documentsState.documents
        .where((d) => d.assetId == currentAsset.id)
        .toList();

    final ownership = sl<CalculateAssetOwnershipUseCase>().call(
      purchasePrice: currentAsset.purchasePrice,
      maintenanceRecords: linkedMaintenance,
    );

    final hasImage = currentAsset.imagePath != null &&
        currentAsset.imagePath!.isNotEmpty &&
        File(currentAsset.imagePath!).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: Text('assets.details_title'.tr()),
        actions: <Widget>[
          IconButton(
            tooltip: 'analytics.export_pdf'.tr(),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PdfReportPreviewPage(
                    title: currentAsset.name,
                    buildPdf: () => sl<PdfReportService>()
                        .generateSingleAssetReport(
                      asset: currentAsset,
                      category: category,
                      warranty: linkedWarranty,
                      maintenanceList: linkedMaintenance,
                      currencyCode: settings.currencyCode,
                      localeCode: locale,
                    ),
                  ),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'assets.qr_code'.tr(),
            icon: const Icon(Icons.qr_code_2_rounded),
            onPressed: () => _showQrDialog(context, currentAsset),
          ),
          IconButton(
            tooltip: 'common.edit'.tr(),
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push(
              RouteConstants.assetEdit.replaceFirst(':id', currentAsset.id),
            ),
          ),
          IconButton(
            tooltip: 'common.delete'.tr(),
            icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
            onPressed: () => _confirmDelete(context, currentAsset),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (hasImage) ...<Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(currentAsset.imagePath!),
                      height: 190,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: (category != null
                                ? Color(category.colorValue)
                                : theme.colorScheme.primary)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        CategoryIconHelper.fromCodePoint(
                          category?.iconCodePoint ?? 0,
                        ),
                        size: 28,
                        color: category != null
                            ? Color(category.colorValue)
                            : theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            currentAsset.name,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            category?.localizedName(locale) ?? '',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(
                      label: 'assets.conditions.${currentAsset.condition}'.tr(),
                      color: theme.colorScheme.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Ownership Financial Summary
          SectionHeader(title: 'assets.financial_summary'.tr()),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              children: <Widget>[
                _InfoRow(
                  label: 'assets.purchase_price'.tr(),
                  value: CurrencyFormatter.format(
                    ownership.purchasePrice,
                    currencyCode: settings.currencyCode,
                    localeCode: locale,
                  ),
                ),
                const Divider(height: 20),
                _InfoRow(
                  label: 'assets.total_maintenance'.tr(),
                  value: CurrencyFormatter.format(
                    ownership.totalMaintenanceCost,
                    currencyCode: settings.currencyCode,
                    localeCode: locale,
                  ),
                ),
                const Divider(height: 20),
                _InfoRow(
                  label: 'assets.total_ownership'.tr(),
                  value: CurrencyFormatter.format(
                    ownership.totalOwnershipCost,
                    currencyCode: settings.currencyCode,
                    localeCode: locale,
                  ),
                  highlight: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Specifications
          SectionHeader(title: 'assets.specifications'.tr()),
          const SizedBox(height: 8),
          AppCard(
            child: Column(
              children: <Widget>[
                _InfoRow(
                  label: 'assets.purchase_date'.tr(),
                  value: DateFormatter.formatDate(
                    currentAsset.purchaseDate,
                    locale,
                  ),
                ),
                if (currentAsset.brand != null) ...<Widget>[
                  const Divider(height: 20),
                  _InfoRow(label: 'assets.brand'.tr(), value: currentAsset.brand!),
                ],
                if (currentAsset.model != null) ...<Widget>[
                  const Divider(height: 20),
                  _InfoRow(label: 'assets.model'.tr(), value: currentAsset.model!),
                ],
                if (currentAsset.serialNumber != null) ...<Widget>[
                  const Divider(height: 20),
                  _InfoRow(
                    label: 'assets.serial_number'.tr(),
                    value: currentAsset.serialNumber!,
                  ),
                ],
                if (currentAsset.notes != null) ...<Widget>[
                  const Divider(height: 20),
                  _InfoRow(label: 'assets.notes'.tr(), value: currentAsset.notes!),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Warranty Section
          SectionHeader(
            title: 'assets.warranty_section'.tr(),
            actionLabel: linkedWarranty == null
                ? 'warranties.add_title'.tr()
                : 'common.edit'.tr(),
            onAction: () {
              if (linkedWarranty == null) {
                context.push(
                  '${RouteConstants.warrantyAdd}?assetId=${currentAsset.id}',
                );
              } else {
                context.push(
                  RouteConstants.warrantyEdit
                      .replaceFirst(':id', linkedWarranty.id),
                );
              }
            },
          ),
          const SizedBox(height: 8),
          if (linkedWarranty == null)
            AppCard(
              child: Text(
                'assets.no_warranty'.tr(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            AppCard(
              onTap: () => context.push(
                RouteConstants.warrantyEdit
                    .replaceFirst(':id', linkedWarranty.id),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          linkedWarranty.provider ??
                              'warranties.title'.tr(),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${DateFormatter.formatDate(linkedWarranty.startDate, locale)} → ${DateFormatter.formatDate(linkedWarranty.endDate, locale)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _warrantyStatusBadge(linkedWarranty.status),
                ],
              ),
            ),
          const SizedBox(height: 16),

          // Maintenance Section
          SectionHeader(
            title: 'assets.maintenance_section'.tr(),
            actionLabel: 'maintenance.add_title'.tr(),
            onAction: () => context.push(
              '${RouteConstants.maintenanceAdd}?assetId=${currentAsset.id}',
            ),
          ),
          const SizedBox(height: 8),
          if (linkedMaintenance.isEmpty)
            AppCard(
              child: Text(
                'assets.no_maintenance'.tr(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            ...linkedMaintenance.map(
              (record) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  onTap: () => context.push(
                    RouteConstants.maintenanceEdit
                        .replaceFirst(':id', record.id),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              record.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormatter.formatDate(
                                record.maintenanceDate,
                                locale,
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(
                          record.cost,
                          currencyCode: settings.currencyCode,
                          localeCode: locale,
                        ),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),

          // Reminders Section
          SectionHeader(
            title: 'assets.reminders_section'.tr(),
            actionLabel: 'reminders.add_title'.tr(),
            onAction: () => context.push(
              '${RouteConstants.reminderAdd}?assetId=${currentAsset.id}',
            ),
          ),
          const SizedBox(height: 8),
          if (linkedReminders.isEmpty)
            AppCard(
              child: Text(
                'assets.no_reminders'.tr(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            ...linkedReminders.map(
              (rem) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  onTap: () => context.push(
                    RouteConstants.reminderEdit.replaceFirst(':id', rem.id),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        rem.isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.notifications_active_outlined,
                        color: rem.isCompleted
                            ? AppColors.success
                            : theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              rem.title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                decoration: rem.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            Text(
                              DateFormatter.formatDateTime(
                                rem.scheduledDate,
                                locale,
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),

          // Documents Section
          SectionHeader(
            title: 'assets.documents_section'.tr(),
            actionLabel: 'documents.add_title'.tr(),
            onAction: () => context.push(
              '${RouteConstants.documentAdd}?assetId=${currentAsset.id}',
            ),
          ),
          const SizedBox(height: 8),
          if (linkedDocuments.isEmpty)
            AppCard(
              child: Text(
                'assets.no_documents'.tr(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            ...linkedDocuments.map(
              (doc) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DocumentViewerPage(document: doc),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        doc.isPdf
                            ? Icons.picture_as_pdf_rounded
                            : Icons.image_outlined,
                        color: doc.isPdf
                            ? AppColors.error
                            : theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              doc.name,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'documents.types.${doc.type}'.tr(),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _showQrDialog(BuildContext context, AssetEntity asset) async {
    final qrPayload = '${AppConstants.qrPrefix}${asset.id}';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('assets.qr_code'.tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: QrImageView(
                data: qrPayload,
                version: QrVersions.auto,
                size: 200,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              asset.name,
              style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('common.close'.tr()),
          ),
        ],
      ),
    );
  }

  Widget _warrantyStatusBadge(WarrantyStatus status) {
    return switch (status) {
      WarrantyStatus.active => StatusBadge(
          label: 'warranties.status.active'.tr(),
          color: AppColors.success,
        ),
      WarrantyStatus.expiringSoon => StatusBadge(
          label: 'warranties.status.expiring_soon'.tr(),
          color: AppColors.warning,
        ),
      WarrantyStatus.expired => StatusBadge(
          label: 'warranties.status.expired'.tr(),
          color: AppColors.error,
        ),
    };
  }

  Future<void> _confirmDelete(BuildContext context, AssetEntity asset) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'assets.delete_title'.tr(),
      message: 'assets.delete_message'.tr(
        namedArgs: <String, String>{'name': asset.name},
      ),
      confirmLabel: 'common.delete'.tr(),
    );
    if (!confirmed || !context.mounted) return;

    final ok = await context.read<AssetsCubit>().deleteAsset(asset.id);
    if (!context.mounted) return;

    if (ok) {
      await Future.wait<void>(<Future<void>>[
        context.read<WarrantiesCubit>().loadWarranties(),
        context.read<MaintenanceCubit>().loadMaintenance(),
        context.read<RemindersCubit>().loadReminders(),
        context.read<DocumentsCubit>().loadDocuments(),
      ]);
      if (context.mounted) {
        context.showSuccessSnackBar('common.success_deleted'.tr());
        context.pop();
      }
    } else {
      context.showErrorSnackBar('common.error_generic'.tr());
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
              color: highlight ? theme.colorScheme.primary : null,
            ),
          ),
        ),
      ],
    );
  }
}
