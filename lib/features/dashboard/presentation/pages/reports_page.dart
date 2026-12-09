import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:printing/printing.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/services/pdf_report_service.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/widgets/app_card.dart';
import '../../../assets/presentation/cubit/assets_cubit.dart';
import '../../../maintenance/presentation/cubit/maintenance_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../warranties/domain/entities/warranty_entity.dart';
import '../../../warranties/presentation/cubit/warranties_cubit.dart';
import '../../domain/usecases/get_expense_analytics_usecase.dart';

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final reports = <(ReportType, String, IconData)>[
      (
        ReportType.completeAssets,
        'analytics.report_complete_assets'.tr(),
        Icons.devices_other_rounded,
      ),
      (
        ReportType.warranty,
        'analytics.report_warranty'.tr(),
        Icons.verified_user_outlined,
      ),
      (
        ReportType.maintenance,
        'analytics.report_maintenance'.tr(),
        Icons.build_outlined,
      ),
      (
        ReportType.expenses,
        'analytics.report_expenses'.tr(),
        Icons.account_balance_wallet_outlined,
      ),
      (
        ReportType.monthlyExpenses,
        'analytics.report_monthly_expenses'.tr(),
        Icons.calendar_view_month_outlined,
      ),
      (
        ReportType.yearlyExpenses,
        'analytics.report_yearly_expenses'.tr(),
        Icons.calendar_today_outlined,
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text('analytics.reports_title'.tr())),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: reports.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = reports[index];
          return AppCard(
            onTap: () => _openReport(context, item.$1, item.$2),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    item.$3,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    item.$2,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                const Icon(Icons.picture_as_pdf_outlined),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openReport(
    BuildContext context,
    ReportType type,
    String title,
  ) async {
    final assetsState = context.read<AssetsCubit>().state;
    final warrantiesState = context.read<WarrantiesCubit>().state;
    final maintenanceState = context.read<MaintenanceCubit>().state;
    final settings = context.read<SettingsCubit>().state.settings;
    final locale = context.localeCode;
    final pdfService = sl<PdfReportService>();

    Future<Uint8List> buildBytes() async {
      switch (type) {
        case ReportType.completeAssets:
          final warrantiesByAsset = <String, WarrantyEntity>{
            for (final w in warrantiesState.warranties) w.assetId: w,
          };
          return pdfService.generateCompleteAssetsReport(
            assets: assetsState.assets,
            categoriesById: assetsState.categoriesById,
            warrantiesByAssetId: warrantiesByAsset,
            currencyCode: settings.currencyCode,
            localeCode: locale,
          );
        case ReportType.warranty:
          return pdfService.generateWarrantyReport(
            warranties: warrantiesState.warranties,
            assetsById: warrantiesState.assetsById,
            localeCode: locale,
          );
        case ReportType.maintenance:
          return pdfService.generateMaintenanceReport(
            records: maintenanceState.records,
            assetsById: maintenanceState.assetsById,
            currencyCode: settings.currencyCode,
            localeCode: locale,
          );
        case ReportType.expenses:
        case ReportType.monthlyExpenses:
        case ReportType.yearlyExpenses:
        case ReportType.singleAsset:
          final res = await sl<GetExpenseAnalyticsUseCase>().call();
          final analytics = res.fold(
            (_) => const ExpenseAnalyticsData(
              totalPurchaseCost: 0,
              totalMaintenanceCost: 0,
              totalOwnershipCost: 0,
              byAsset: <AssetCostBreakdown>[],
              byCategory: <CategoryCostBreakdown>[],
              monthlyMaintenance: <PeriodCostPoint>[],
              yearlyMaintenance: <PeriodCostPoint>[],
              activeWarranties: 0,
              expiringWarranties: 0,
              expiredWarranties: 0,
            ),
            (d) => d,
          );
          return pdfService.generateExpenseReport(
            analytics: analytics,
            reportType: type,
            currencyCode: settings.currencyCode,
            localeCode: locale,
          );
      }
    }

    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PdfReportPreviewPage(
          title: title,
          buildPdf: buildBytes,
        ),
      ),
    );
  }
}

class PdfReportPreviewPage extends StatelessWidget {
  const PdfReportPreviewPage({
    super.key,
    required this.title,
    required this.buildPdf,
  });

  final String title;
  final Future<Uint8List> Function() buildPdf;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: PdfPreview(
        build: (_) => buildPdf(),
        allowSharing: true,
        allowPrinting: true,
        canChangeOrientation: false,
        canChangePageFormat: false,
        canDebug: false,
        pdfFileName: '${title.replaceAll(' ', '_')}.pdf',
      ),
    );
  }
}
