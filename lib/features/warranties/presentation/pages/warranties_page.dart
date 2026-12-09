import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/constants/app_colors.dart';
import '../../../../core/utils/constants/route_constants.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/helpers/date_formatter.dart';
import '../../../../core/utils/helpers/warranty_calculator.dart';
import '../../../../core/utils/widgets/app_card.dart';
import '../../../../core/utils/widgets/confirm_dialog.dart';
import '../../../../core/utils/widgets/empty_state_widget.dart';
import '../../../../core/utils/widgets/status_badge.dart';
import '../../domain/entities/warranty_entity.dart';
import '../cubit/warranties_cubit.dart';
import '../cubit/warranties_state.dart';

class WarrantiesPage extends StatefulWidget {
  const WarrantiesPage({super.key});

  @override
  State<WarrantiesPage> createState() => _WarrantiesPageState();
}

class _WarrantiesPageState extends State<WarrantiesPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<WarrantiesCubit>().state.searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.localeCode;
    return Scaffold(
      appBar: AppBar(title: Text('warranties.title'.tr())),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(RouteConstants.warrantyAdd),
        icon: const Icon(Icons.add_rounded),
        label: Text('warranties.add_title'.tr()),
      ),
      body: BlocBuilder<WarrantiesCubit, WarrantiesState>(
        builder: (context, state) {
          if (state.status == WarrantiesStatus.loading &&
              state.warranties.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final filtered = state.filteredWarranties;

          return Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) =>
                      context.read<WarrantiesCubit>().setSearchQuery(v),
                  decoration: InputDecoration(
                    hintText: 'warranties.search_hint'.tr(),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: state.searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              context
                                  .read<WarrantiesCubit>()
                                  .setSearchQuery('');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  children: <Widget>[
                    _buildFilterChip(
                      context,
                      label: 'warranties.status.all'.tr(),
                      selected: state.statusFilter == null,
                      onSelected: () =>
                          context.read<WarrantiesCubit>().setStatusFilter(null),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      context,
                      label: 'warranties.status.active'.tr(),
                      selected: state.statusFilter == WarrantyStatus.active,
                      onSelected: () => context
                          .read<WarrantiesCubit>()
                          .setStatusFilter(WarrantyStatus.active),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      context,
                      label: 'warranties.status.expiring_soon'.tr(),
                      selected:
                          state.statusFilter == WarrantyStatus.expiringSoon,
                      onSelected: () => context
                          .read<WarrantiesCubit>()
                          .setStatusFilter(WarrantyStatus.expiringSoon),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                      context,
                      label: 'warranties.status.expired'.tr(),
                      selected: state.statusFilter == WarrantyStatus.expired,
                      onSelected: () => context
                          .read<WarrantiesCubit>()
                          .setStatusFilter(WarrantyStatus.expired),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.verified_user_outlined,
                        title: 'warranties.empty_title'.tr(),
                        subtitle: 'warranties.empty_subtitle'.tr(),
                        actionLabel: 'warranties.add_title'.tr(),
                        onAction: () => context.push(RouteConstants.warrantyAdd),
                      )
                    : RefreshIndicator(
                        onRefresh: () =>
                            context.read<WarrantiesCubit>().loadWarranties(),
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final warranty = filtered[index];
                            final assetName =
                                state.assetsById[warranty.assetId]?.name ??
                                    'common.unknown_asset'.tr();
                            return _WarrantyCard(
                              warranty: warranty,
                              assetName: assetName,
                              localeCode: locale,
                              onTap: () => context.push(
                                RouteConstants.warrantyEdit
                                    .replaceFirst(':id', warranty.id),
                              ),
                              onDelete: () =>
                                  _deleteWarranty(context, warranty),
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

  Widget _buildFilterChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    return FilterChip(
      selected: selected,
      label: Text(label),
      onSelected: (_) => onSelected(),
    );
  }

  Future<void> _deleteWarranty(
    BuildContext context,
    WarrantyEntity warranty,
  ) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'warranties.delete_title'.tr(),
      message: 'warranties.delete_message'.tr(),
      confirmLabel: 'common.delete'.tr(),
    );
    if (!confirmed || !context.mounted) return;
    final ok = await context.read<WarrantiesCubit>().deleteWarranty(warranty);
    if (context.mounted && ok) {
      context.showSuccessSnackBar('common.success_deleted'.tr());
    }
  }
}

class _WarrantyCard extends StatelessWidget {
  const _WarrantyCard({
    required this.warranty,
    required this.assetName,
    required this.localeCode,
    required this.onTap,
    required this.onDelete,
  });

  final WarrantyEntity warranty;
  final String assetName;
  final String localeCode;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = warranty.status;
    final days = warranty.remainingDays;

    final (statusColor, statusLabel) = switch (status) {
      WarrantyStatus.active => (
          AppColors.success,
          'warranties.status.active'.tr()
        ),
      WarrantyStatus.expiringSoon => (
          AppColors.warning,
          'warranties.status.expiring_soon'.tr()
        ),
      WarrantyStatus.expired => (
          AppColors.error,
          'warranties.status.expired'.tr()
        ),
    };

    final remainingText = days == 0
        ? 'common.expires_today'.tr()
        : days > 0
            ? 'common.days_left'.tr(
                namedArgs: <String, String>{'count': '$days'},
              )
            : 'common.days_ago'.tr(
                namedArgs: <String, String>{'count': '${days.abs()}'},
              );

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  assetName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              StatusBadge(label: statusLabel, color: statusColor),
              IconButton(
                icon: Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: theme.colorScheme.error,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          if (warranty.provider != null) ...<Widget>[
            Text(
              warranty.provider!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                '${DateFormatter.formatDate(warranty.startDate, localeCode)} → ${DateFormatter.formatDate(warranty.endDate, localeCode)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                remainingText,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
