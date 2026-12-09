import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/constants/app_colors.dart';
import '../../../../core/utils/constants/route_constants.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/helpers/currency_formatter.dart';
import '../../../../core/utils/helpers/date_formatter.dart';
import '../../../../core/utils/widgets/app_card.dart';
import '../../../../core/utils/widgets/category_icon_helper.dart';
import '../../../../core/utils/widgets/section_header.dart';
import '../../../../core/utils/widgets/stat_card.dart';
import '../../../../core/utils/widgets/status_badge.dart';
import '../../../reminders/presentation/cubit/reminders_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../cubit/dashboard_cubit.dart';
import '../cubit/dashboard_state.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state.settings;
    final locale = context.localeCode;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.shield_rounded,
                color: theme.colorScheme.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'dashboard.title'.tr(),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'nav.warranties'.tr(),
            icon: const Icon(Icons.verified_user_outlined),
            onPressed: () => context.push(RouteConstants.warranties),
          ),
          IconButton(
            tooltip: 'nav.maintenance'.tr(),
            icon: const Icon(Icons.build_outlined),
            onPressed: () => context.push(RouteConstants.maintenance),
          ),
          IconButton(
            tooltip: 'nav.documents'.tr(),
            icon: const Icon(Icons.folder_copy_outlined),
            onPressed: () => context.push(RouteConstants.documents),
          ),
          IconButton(
            tooltip: 'nav.analytics'.tr(),
            icon: const Icon(Icons.bar_chart_rounded),
            onPressed: () => context.push(RouteConstants.analytics),
          ),
        ],
      ),
      body: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, state) {
          if (state.status == DashboardStatus.loading && state.summary == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.status == DashboardStatus.error && state.summary == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(state.errorMessage ?? 'common.error_generic'.tr()),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () =>
                        context.read<DashboardCubit>().loadDashboard(),
                    child: Text('common.retry'.tr()),
                  ),
                ],
              ),
            );
          }

          final summary = state.summary;
          if (summary == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: () => context.read<DashboardCubit>().loadDashboard(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: <Widget>[
                _HeroValuationCard(
                  summary: summary,
                  currencyCode: settings.currencyCode,
                  localeCode: locale,
                ),
                const SizedBox(height: 16),

                // Quick Actions
                SectionHeader(title: 'dashboard.quick_actions'.tr()),
                const SizedBox(height: 10),
                GridView(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    mainAxisExtent: 94,
                  ),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: <Widget>[
                    _QuickActionTile(
                      icon: Icons.add_box_outlined,
                      label: 'dashboard.add_asset'.tr(),
                      color: AppColors.primary,
                      onTap: () => context.push(RouteConstants.assetAdd),
                    ),
                    _QuickActionTile(
                      icon: Icons.verified_user_outlined,
                      label: 'dashboard.add_warranty'.tr(),
                      color: AppColors.secondary,
                      onTap: () => context.push(RouteConstants.warrantyAdd),
                    ),
                    _QuickActionTile(
                      icon: Icons.build_circle_outlined,
                      label: 'dashboard.add_maintenance'.tr(),
                      color: AppColors.info,
                      onTap: () => context.push(RouteConstants.maintenanceAdd),
                    ),
                    _QuickActionTile(
                      icon: Icons.alarm_add_outlined,
                      label: 'dashboard.add_reminder'.tr(),
                      color: AppColors.warning,
                      onTap: () => context.push(RouteConstants.reminderAdd),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // KPI Grid
                GridView(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 146,
                  ),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: <Widget>[
                    StatCard(
                      label: 'dashboard.total_assets'.tr(),
                      value: CurrencyFormatter.formatNumber(
                        summary.totalAssets,
                        localeCode: locale,
                      ),
                      icon: Icons.devices_other_rounded,
                      accentColor: AppColors.primary,
                      onTap: () => context.go(RouteConstants.assets),
                    ),
                    StatCard(
                      label: 'dashboard.active_warranties'.tr(),
                      value: CurrencyFormatter.formatNumber(
                        summary.activeWarranties,
                        localeCode: locale,
                      ),
                      icon: Icons.verified_rounded,
                      accentColor: AppColors.success,
                      onTap: () => context.push(RouteConstants.warranties),
                    ),
                    StatCard(
                      label: 'dashboard.expiring_warranties'.tr(),
                      value: CurrencyFormatter.formatNumber(
                        summary.expiringWarranties,
                        localeCode: locale,
                      ),
                      icon: Icons.warning_amber_rounded,
                      accentColor: AppColors.warning,
                      onTap: () => context.push(RouteConstants.warranties),
                    ),
                    StatCard(
                      label: 'dashboard.expired_warranties'.tr(),
                      value: CurrencyFormatter.formatNumber(
                        summary.expiredWarranties,
                        localeCode: locale,
                      ),
                      icon: Icons.gpp_bad_outlined,
                      accentColor: AppColors.error,
                      onTap: () => context.push(RouteConstants.warranties),
                    ),
                    StatCard(
                      label: 'dashboard.upcoming_maintenance'.tr(),
                      value: CurrencyFormatter.formatNumber(
                        summary.upcomingMaintenanceCount,
                        localeCode: locale,
                      ),
                      icon: Icons.event_repeat_rounded,
                      accentColor: AppColors.info,
                      onTap: () => context.push(RouteConstants.maintenance),
                    ),
                    StatCard(
                      label: 'dashboard.total_maintenance_cost'.tr(),
                      value: CurrencyFormatter.format(
                        summary.totalMaintenanceCost,
                        currencyCode: settings.currencyCode,
                        localeCode: locale,
                      ),
                      icon: Icons.payments_outlined,
                      accentColor: AppColors.secondary,
                      onTap: () => context.push(RouteConstants.maintenance),
                    ),
                  ],
                ),

                if (summary.expiringWarrantyItems.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 20),
                  SectionHeader(
                    title: 'dashboard.warranty_alerts'.tr(),
                    actionLabel: 'common.view_all'.tr(),
                    onAction: () => context.push(RouteConstants.warranties),
                  ),
                  const SizedBox(height: 8),
                  ...summary.expiringWarrantyItems.map((warranty) {
                    final assetName =
                        summary.assetsById[warranty.assetId]?.name ??
                            'common.unknown_asset'.tr();
                    final days = warranty.remainingDays;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        onTap: () => context.push(
                          RouteConstants.warrantyEdit
                              .replaceFirst(':id', warranty.id),
                        ),
                        borderColor: AppColors.warning.withValues(alpha: 0.4),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: <Widget>[
                            const Icon(
                              Icons.warning_amber_rounded,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    assetName,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    DateFormatter.formatDate(
                                      warranty.endDate,
                                      locale,
                                    ),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            StatusBadge(
                              label: days == 0
                                  ? 'common.expires_today'.tr()
                                  : 'common.days_left'.tr(
                                      namedArgs: <String, String>{
                                        'count': '$days',
                                      },
                                    ),
                              color: AppColors.warning,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],

                const SizedBox(height: 20),
                SectionHeader(
                  title: 'dashboard.recent_assets'.tr(),
                  actionLabel: 'common.view_all'.tr(),
                  onAction: () => context.go(RouteConstants.assets),
                ),
                const SizedBox(height: 8),
                if (summary.recentAssets.isEmpty)
                  AppCard(
                    child: Text(
                      'dashboard.no_recent_assets'.tr(),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  ...summary.recentAssets.map((asset) {
                    final category = summary.categoriesById[asset.categoryId];
                    final catColor = category != null
                        ? Color(category.colorValue)
                        : theme.colorScheme.primary;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        onTap: () => context.push(
                          RouteConstants.assetDetail
                              .replaceFirst(':id', asset.id),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: <Widget>[
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: catColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                CategoryIconHelper.fromCodePoint(
                                  category?.iconCodePoint ?? 0,
                                ),
                                color: catColor,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    asset.name,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    category?.localizedName(locale) ?? '',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              CurrencyFormatter.format(
                                asset.purchasePrice,
                                currencyCode: settings.currencyCode,
                                localeCode: locale,
                              ),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                const SizedBox(height: 20),
                SectionHeader(
                  title: 'dashboard.upcoming_reminders'.tr(),
                  actionLabel: 'common.view_all'.tr(),
                  onAction: () => context.go(RouteConstants.reminders),
                ),
                const SizedBox(height: 8),
                if (summary.upcomingReminders.isEmpty)
                  AppCard(
                    child: Text(
                      'dashboard.no_upcoming_reminders'.tr(),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  ...summary.upcomingReminders.map((reminder) {
                    final assetName = reminder.assetId != null
                        ? summary.assetsById[reminder.assetId!]?.name
                        : null;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        onTap: () => context.push(
                          RouteConstants.reminderEdit
                              .replaceFirst(':id', reminder.id),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: <Widget>[
                            IconButton(
                              onPressed: () => context
                                  .read<RemindersCubit>()
                                  .toggleCompleted(reminder),
                              icon: Icon(
                                Icons.radio_button_unchecked_rounded,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    reminder.title,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    [
                                      DateFormatter.formatDateTime(
                                        reminder.scheduledDate,
                                        locale,
                                      ),
                                      ?assetName,
                                    ].join(' • '),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: reminder.isOverdue
                                          ? AppColors.error
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeroValuationCard extends StatelessWidget {
  const _HeroValuationCard({
    required this.summary,
    required this.currencyCode,
    required this.localeCode,
  });

  final DashboardSummary summary;
  final String currencyCode;
  final String localeCode;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[AppColors.primary, AppColors.primaryDark],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'dashboard.welcome'.tr(),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            CurrencyFormatter.format(
              summary.totalAssetValue,
              currencyCode: currencyCode,
              localeCode: localeCode,
            ),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'dashboard.total_asset_value'.tr(),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 6),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
