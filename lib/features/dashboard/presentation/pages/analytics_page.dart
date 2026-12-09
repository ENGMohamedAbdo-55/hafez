import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/utils/constants/app_colors.dart';
import '../../../../core/utils/constants/route_constants.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/helpers/currency_formatter.dart';
import '../../../../core/utils/widgets/app_card.dart';
import '../../../../core/utils/widgets/section_header.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../domain/usecases/get_expense_analytics_usecase.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  late Future<ExpenseAnalyticsData?> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<ExpenseAnalyticsData?> _load() async {
    final res = await sl<GetExpenseAnalyticsUseCase>().call();
    return res.fold((_) => null, (data) => data);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state.settings;
    final locale = context.localeCode;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('analytics.title'.tr()),
        actions: <Widget>[
          IconButton(
            tooltip: 'analytics.export_pdf'.tr(),
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () => context.push(RouteConstants.reports),
          ),
        ],
      ),
      body: FutureBuilder<ExpenseAnalyticsData?>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data;
          if (data == null) {
            return Center(child: Text('common.no_data'.tr()));
          }

          return RefreshIndicator(
            onRefresh: () async {
              setState(() => _future = _load());
              await _future;
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: <Widget>[
                AppCard(
                  child: Column(
                    children: <Widget>[
                      _FinancialRow(
                        label: 'analytics.total_purchase'.tr(),
                        value: CurrencyFormatter.format(
                          data.totalPurchaseCost,
                          currencyCode: settings.currencyCode,
                          localeCode: locale,
                        ),
                      ),
                      const Divider(height: 20),
                      _FinancialRow(
                        label: 'analytics.total_maintenance'.tr(),
                        value: CurrencyFormatter.format(
                          data.totalMaintenanceCost,
                          currencyCode: settings.currencyCode,
                          localeCode: locale,
                        ),
                      ),
                      const Divider(height: 20),
                      _FinancialRow(
                        label: 'analytics.total_ownership'.tr(),
                        value: CurrencyFormatter.format(
                          data.totalOwnershipCost,
                          currencyCode: settings.currencyCode,
                          localeCode: locale,
                        ),
                        highlight: true,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'analytics.valuation_note'.tr(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Monthly Spending Chart
                SectionHeader(title: 'analytics.monthly_spending'.tr()),
                const SizedBox(height: 8),
                AppCard(
                  child: SizedBox(
                    height: 210,
                    child: _buildMonthlyChart(context, data),
                  ),
                ),
                const SizedBox(height: 20),

                // By Category Breakdown
                SectionHeader(title: 'analytics.by_category'.tr()),
                const SizedBox(height: 8),
                if (data.byCategory.isEmpty)
                  AppCard(child: Text('common.no_data'.tr()))
                else
                  AppCard(
                    child: Column(
                      children: <Widget>[
                        if (data.totalMaintenanceCost > 0) ...<Widget>[
                          SizedBox(
                            height: 180,
                            child: PieChart(
                              PieChartData(
                                sectionsSpace: 2,
                                centerSpaceRadius: 36,
                                sections: data.byCategory
                                    .where((c) => c.maintenanceCost > 0)
                                    .map(
                                      (c) => PieChartSectionData(
                                        color: Color(c.category.colorValue),
                                        value: c.maintenanceCost,
                                        title:
                                            '${((c.maintenanceCost / data.totalMaintenanceCost) * 100).round()}%',
                                        radius: 52,
                                        titleStyle: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        ...data.byCategory.map(
                          (c) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: <Widget>[
                                CircleAvatar(
                                  radius: 6,
                                  backgroundColor: Color(c.category.colorValue),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(c.category.localizedName(locale)),
                                ),
                                Text(
                                  CurrencyFormatter.format(
                                    c.maintenanceCost,
                                    currencyCode: settings.currencyCode,
                                    localeCode: locale,
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),

                // Top Assets by Maintenance Cost
                SectionHeader(title: 'analytics.by_asset'.tr()),
                const SizedBox(height: 8),
                if (data.byAsset.isEmpty)
                  AppCard(child: Text('common.no_data'.tr()))
                else
                  AppCard(
                    child: Column(
                      children: data.byAsset.take(8).map((item) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  item.asset.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                CurrencyFormatter.format(
                                  item.maintenanceCost,
                                  currencyCode: settings.currencyCode,
                                  localeCode: locale,
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                const SizedBox(height: 20),

                // Yearly Spending
                SectionHeader(title: 'analytics.yearly_spending'.tr()),
                const SizedBox(height: 8),
                if (data.yearlyMaintenance.isEmpty)
                  AppCard(child: Text('common.no_data'.tr()))
                else
                  AppCard(
                    child: Column(
                      children: data.yearlyMaintenance.map((y) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(y.label),
                              Text(
                                CurrencyFormatter.format(
                                  y.amount,
                                  currencyCode: settings.currencyCode,
                                  localeCode: locale,
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                const SizedBox(height: 20),

                // Warranty Stats
                SectionHeader(title: 'analytics.warranty_stats'.tr()),
                const SizedBox(height: 8),
                AppCard(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: <Widget>[
                      _WarrantyStat(
                        label: 'warranties.status.active'.tr(),
                        count: data.activeWarranties,
                        color: AppColors.success,
                      ),
                      _WarrantyStat(
                        label: 'warranties.status.expiring_soon'.tr(),
                        count: data.expiringWarranties,
                        color: AppColors.warning,
                      ),
                      _WarrantyStat(
                        label: 'warranties.status.expired'.tr(),
                        count: data.expiredWarranties,
                        color: AppColors.error,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMonthlyChart(BuildContext context, ExpenseAnalyticsData data) {
    final points = data.monthlyMaintenance;
    final maxVal = points.fold<double>(
      100,
      (prev, p) => math.max(prev, p.amount),
    );
    final barColor = Theme.of(context).colorScheme.primary;

    return BarChart(
      BarChartData(
        maxY: maxVal * 1.2,
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: const AxisTitles(),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= points.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    points[idx].label,
                    style: const TextStyle(fontSize: 11),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List<BarChartGroupData>.generate(points.length, (index) {
          return BarChartGroupData(
            x: index,
            barRods: <BarChartRodData>[
              BarChartRodData(
                toY: points[index].amount,
                color: barColor,
                width: 18,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(6),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _FinancialRow extends StatelessWidget {
  const _FinancialRow({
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
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: highlight ? FontWeight.w800 : FontWeight.w700,
            color: highlight ? theme.colorScheme.primary : null,
          ),
        ),
      ],
    );
  }
}

class _WarrantyStat extends StatelessWidget {
  const _WarrantyStat({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(
          '$count',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
