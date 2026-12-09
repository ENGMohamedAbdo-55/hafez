import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/constants/route_constants.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/helpers/currency_formatter.dart';
import '../../../../core/utils/helpers/date_formatter.dart';
import '../../../../core/utils/validators/app_validators.dart';
import '../../../../core/utils/widgets/app_card.dart';
import '../../../../core/utils/widgets/confirm_dialog.dart';
import '../../../../core/utils/widgets/empty_state_widget.dart';
import '../../../assets/presentation/cubit/assets_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../domain/entities/maintenance_entity.dart';
import '../cubit/maintenance_cubit.dart';
import '../cubit/maintenance_state.dart';

class MaintenancePage extends StatelessWidget {
  const MaintenancePage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state.settings;
    final assets = context.watch<AssetsCubit>().state.assets;
    final locale = context.localeCode;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('maintenance.title'.tr()),
        actions: <Widget>[
          IconButton(
            tooltip: 'assets.filter_price_range'.tr(),
            icon: const Icon(Icons.payments_outlined),
            onPressed: () => _pickCostRange(context),
          ),
          IconButton(
            tooltip: 'maintenance.filter_by_date'.tr(),
            icon: const Icon(Icons.date_range_outlined),
            onPressed: () => _pickDateRange(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(RouteConstants.maintenanceAdd),
        icon: const Icon(Icons.add_rounded),
        label: Text('maintenance.add_title'.tr()),
      ),
      body: BlocBuilder<MaintenanceCubit, MaintenanceState>(
        builder: (context, state) {
          if (state.status == MaintenanceStatus.loading &&
              state.records.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final filtered = state.filteredRecords;

          return Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: AppCard(
                  backgroundColor:
                      theme.colorScheme.primary.withValues(alpha: 0.08),
                  borderColor:
                      theme.colorScheme.primary.withValues(alpha: 0.25),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        'maintenance.total_spent'.tr(),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(
                          state.totalFilteredCost,
                          currencyCode: settings.currencyCode,
                          localeCode: locale,
                        ),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        initialValue: state.selectedAssetId,
                        decoration: InputDecoration(
                          labelText: 'maintenance.filter_by_asset'.tr(),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: <DropdownMenuItem<String?>>[
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text('maintenance.all_assets'.tr()),
                          ),
                          ...assets.map(
                            (a) => DropdownMenuItem<String?>(
                              value: a.id,
                              child: Text(
                                a.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (val) => context
                            .read<MaintenanceCubit>()
                            .setAssetFilter(val),
                      ),
                    ),
                    if (state.selectedAssetId != null ||
                        state.startDateFilter != null ||
                        state.minCostFilter != null ||
                        state.maxCostFilter != null) ...<Widget>[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'common.clear'.tr(),
                        onPressed: () =>
                            context.read<MaintenanceCubit>().clearFilters(),
                        icon: const Icon(Icons.filter_alt_off_outlined),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.build_circle_outlined,
                        title: 'maintenance.empty_title'.tr(),
                        subtitle: 'maintenance.empty_subtitle'.tr(),
                        actionLabel: 'maintenance.add_title'.tr(),
                        onAction: () =>
                            context.push(RouteConstants.maintenanceAdd),
                      )
                    : RefreshIndicator(
                        onRefresh: () =>
                            context.read<MaintenanceCubit>().loadMaintenance(),
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final record = filtered[index];
                            final assetName =
                                state.assetsById[record.assetId]?.name ??
                                    'common.unknown_asset'.tr();
                            return AppCard(
                              onTap: () => context.push(
                                RouteConstants.maintenanceEdit
                                    .replaceFirst(':id', record.id),
                              ),
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: Text(
                                          record.title,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        CurrencyFormatter.format(
                                          record.cost,
                                          currencyCode: settings.currencyCode,
                                          localeCode: locale,
                                        ),
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          Icons.delete_outline,
                                          size: 20,
                                          color: theme.colorScheme.error,
                                        ),
                                        onPressed: () =>
                                            _deleteRecord(context, record),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '$assetName • ${DateFormatter.formatDate(record.maintenanceDate, locale)}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  if (record.description.isNotEmpty) ...<Widget>[
                                    const SizedBox(height: 6),
                                    Text(
                                      record.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _pickDateRange(BuildContext context) async {
    final cubit = context.read<MaintenanceCubit>();
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 5),
      initialDateRange:
          cubit.state.startDateFilter != null && cubit.state.endDateFilter != null
              ? DateTimeRange(
                  start: cubit.state.startDateFilter!,
                  end: cubit.state.endDateFilter!,
                )
              : null,
    );
    if (range != null) {
      cubit.setDateRangeFilter(startDate: range.start, endDate: range.end);
    }
  }

  Future<void> _pickCostRange(BuildContext context) async {
    final cubit = context.read<MaintenanceCubit>();
    final minCtrl = TextEditingController(
      text: cubit.state.minCostFilter?.toStringAsFixed(0) ?? '',
    );
    final maxCtrl = TextEditingController(
      text: cubit.state.maxCostFilter?.toStringAsFixed(0) ?? '',
    );

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('assets.filter_price_range'.tr()),
        content: Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: minCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'assets.min_price'.tr()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: maxCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: 'assets.max_price'.tr()),
              ),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              cubit.setCostRangeFilter();
              Navigator.of(ctx).pop();
            },
            child: Text('common.clear'.tr()),
          ),
          FilledButton(
            onPressed: () {
              cubit.setCostRangeFilter(
                minCost: AppValidators.parseLocalizedDouble(minCtrl.text),
                maxCost: AppValidators.parseLocalizedDouble(maxCtrl.text),
              );
              Navigator.of(ctx).pop();
            },
            child: Text('common.apply'.tr()),
          ),
        ],
      ),
    );

    minCtrl.dispose();
    maxCtrl.dispose();
  }

  Future<void> _deleteRecord(
    BuildContext context,
    MaintenanceEntity record,
  ) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'maintenance.delete_title'.tr(),
      message: 'maintenance.delete_message'.tr(),
      confirmLabel: 'common.delete'.tr(),
    );
    if (!confirmed || !context.mounted) return;
    final ok = await context.read<MaintenanceCubit>().deleteMaintenance(record);
    if (context.mounted && ok) {
      context.showSuccessSnackBar('common.success_deleted'.tr());
    }
  }
}
