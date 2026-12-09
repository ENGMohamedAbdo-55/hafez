import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/constants/app_colors.dart';
import '../../../../core/utils/constants/app_constants.dart';
import '../../../../core/utils/constants/route_constants.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/helpers/currency_formatter.dart';
import '../../../../core/utils/helpers/date_formatter.dart';
import '../../../../core/utils/helpers/warranty_calculator.dart';
import '../../../../core/utils/validators/app_validators.dart';
import '../../../../core/utils/widgets/app_card.dart';
import '../../../../core/utils/widgets/category_icon_helper.dart';
import '../../../../core/utils/widgets/empty_state_widget.dart';
import '../../../../core/utils/widgets/status_badge.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../domain/entities/asset_entity.dart';
import '../../domain/entities/category_entity.dart';
import '../cubit/assets_cubit.dart';
import '../cubit/assets_state.dart';

class AssetsListPage extends StatefulWidget {
  const AssetsListPage({super.key});

  @override
  State<AssetsListPage> createState() => _AssetsListPageState();
}

class _AssetsListPageState extends State<AssetsListPage> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: context.read<AssetsCubit>().state.searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state.settings;
    final locale = context.localeCode;

    return Scaffold(
      appBar: AppBar(
        title: Text('assets.title'.tr()),
        actions: <Widget>[
          IconButton(
            tooltip: 'assets.scan_qr'.tr(),
            icon: const Icon(Icons.qr_code_scanner_rounded),
            onPressed: () => context.push(RouteConstants.assetQrScanner),
          ),
          IconButton(
            tooltip: 'dashboard.manage_categories'.tr(),
            icon: const Icon(Icons.category_outlined),
            onPressed: () => context.push(RouteConstants.categories),
          ),
          IconButton(
            tooltip: 'common.filter'.tr(),
            icon: Badge(
              isLabelVisible: context.watch<AssetsCubit>().state.hasActiveFilters,
              child: const Icon(Icons.tune_rounded),
            ),
            onPressed: () => _showFilterSheet(context),
          ),
          IconButton(
            tooltip: 'common.sort'.tr(),
            icon: const Icon(Icons.sort_rounded),
            onPressed: () => _showSortSheet(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(RouteConstants.assetAdd),
        icon: const Icon(Icons.add_rounded),
        label: Text('assets.add_title'.tr()),
      ),
      body: BlocBuilder<AssetsCubit, AssetsState>(
        builder: (context, state) {
          if (state.status == AssetsStatus.loading && state.assets.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final filtered = state.filteredAssets;
          final categories = state.categories;
          final categoriesById = state.categoriesById;

          return Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) =>
                      context.read<AssetsCubit>().setSearchQuery(value),
                  decoration: InputDecoration(
                    hintText: 'assets.search_hint'.tr(),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: state.searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              context.read<AssetsCubit>().setSearchQuery('');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      final selected = state.selectedCategoryId == null;
                      return FilterChip(
                        selected: selected,
                        label: Text('common.all'.tr()),
                        onSelected: (_) =>
                            context.read<AssetsCubit>().setCategoryFilter(null),
                      );
                    }
                    final category = categories[index - 1];
                    final selected = state.selectedCategoryId == category.id;
                    return FilterChip(
                      selected: selected,
                      avatar: Icon(
                        CategoryIconHelper.fromCodePoint(category.iconCodePoint),
                        size: 16,
                        color: Color(category.colorValue),
                      ),
                      label: Text(category.localizedName(locale)),
                      onSelected: (_) => context
                          .read<AssetsCubit>()
                          .setCategoryFilter(selected ? null : category.id),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.devices_other_rounded,
                        title: state.assets.isEmpty
                            ? 'assets.empty_title'.tr()
                            : 'assets.empty_filtered'.tr(),
                        subtitle: state.assets.isEmpty
                            ? 'assets.empty_subtitle'.tr()
                            : 'assets.empty_filtered'.tr(),
                        actionLabel: state.assets.isEmpty
                            ? 'assets.add_title'.tr()
                            : 'common.clear'.tr(),
                        onAction: () {
                          if (state.assets.isEmpty) {
                            context.push(RouteConstants.assetAdd);
                          } else {
                            _searchController.clear();
                            context.read<AssetsCubit>().clearAllFilters();
                          }
                        },
                      )
                    : RefreshIndicator(
                        onRefresh: () =>
                            context.read<AssetsCubit>().loadAssets(),
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final asset = filtered[index];
                            final category = categoriesById[asset.categoryId];
                            final warrantyStatus =
                                state.warrantyStatusByAssetId[asset.id];
                            return _AssetListTile(
                              asset: asset,
                              category: category,
                              warrantyStatus: warrantyStatus,
                              currencyCode: settings.currencyCode,
                              localeCode: locale,
                              onTap: () => context.push(
                                RouteConstants.assetDetail
                                    .replaceFirst(':id', asset.id),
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

  Future<void> _showSortSheet(BuildContext context) async {
    final cubit = context.read<AssetsCubit>();
    final current = cubit.state.sortOption;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                title: Text(
                  'common.sort'.tr(),
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              ...AssetSortOption.values.map((option) {
                final label = switch (option) {
                  AssetSortOption.newest => 'assets.sort_options.newest'.tr(),
                  AssetSortOption.oldest => 'assets.sort_options.oldest'.tr(),
                  AssetSortOption.name => 'assets.sort_options.name'.tr(),
                  AssetSortOption.priceHigh =>
                    'assets.sort_options.price_high'.tr(),
                  AssetSortOption.priceLow =>
                    'assets.sort_options.price_low'.tr(),
                };
                return ListTile(
                  leading: Icon(
                    current == option
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: current == option
                        ? Theme.of(ctx).colorScheme.primary
                        : null,
                  ),
                  title: Text(label),
                  onTap: () {
                    cubit.setSortOption(option);
                    Navigator.of(ctx).pop();
                  },
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showFilterSheet(BuildContext context) async {
    final cubit = context.read<AssetsCubit>();
    final state = cubit.state;
    final locale = context.localeCode;

    String? condition = state.selectedCondition;
    WarrantyStatus? warrantyStatus = state.selectedWarrantyStatus;
    DateTime? startDate = state.purchaseStartDate;
    DateTime? endDate = state.purchaseEndDate;
    final minCtrl = TextEditingController(
      text: state.minPrice != null ? state.minPrice!.toStringAsFixed(0) : '',
    );
    final maxCtrl = TextEditingController(
      text: state.maxPrice != null ? state.maxPrice!.toStringAsFixed(0) : '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  MediaQuery.of(ctx).viewInsets.bottom + 16,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            'common.filter'.tr(),
                            style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          TextButton(
                            onPressed: () {
                              cubit.clearAllFilters();
                              _searchController.clear();
                              Navigator.of(ctx).pop();
                            },
                            child: Text('common.reset'.tr()),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String?>(
                        initialValue: condition,
                        decoration: InputDecoration(
                          labelText: 'assets.condition'.tr(),
                        ),
                        items: <DropdownMenuItem<String?>>[
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text('assets.filter_all_conditions'.tr()),
                          ),
                          ...AppConstants.assetConditions.map(
                            (c) => DropdownMenuItem<String?>(
                              value: c,
                              child: Text('assets.conditions.$c'.tr()),
                            ),
                          ),
                        ],
                        onChanged: (v) => setSheetState(() => condition = v),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<WarrantyStatus?>(
                        initialValue: warrantyStatus,
                        decoration: InputDecoration(
                          labelText: 'warranties.title'.tr(),
                        ),
                        items: <DropdownMenuItem<WarrantyStatus?>>[
                          DropdownMenuItem<WarrantyStatus?>(
                            value: null,
                            child: Text('warranties.status.all'.tr()),
                          ),
                          DropdownMenuItem<WarrantyStatus?>(
                            value: WarrantyStatus.active,
                            child: Text('warranties.status.active'.tr()),
                          ),
                          DropdownMenuItem<WarrantyStatus?>(
                            value: WarrantyStatus.expiringSoon,
                            child: Text('warranties.status.expiring_soon'.tr()),
                          ),
                          DropdownMenuItem<WarrantyStatus?>(
                            value: WarrantyStatus.expired,
                            child: Text('warranties.status.expired'.tr()),
                          ),
                        ],
                        onChanged: (v) =>
                            setSheetState(() => warrantyStatus = v),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'assets.filter_price_range'.tr(),
                        style: Theme.of(ctx).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: TextField(
                              controller: minCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: 'assets.min_price'.tr(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: maxCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: InputDecoration(
                                labelText: 'assets.max_price'.tr(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final range = await showDateRangePicker(
                            context: ctx,
                            firstDate: DateTime(1990),
                            lastDate: DateTime.now(),
                            initialDateRange:
                                startDate != null && endDate != null
                                    ? DateTimeRange(
                                        start: startDate!,
                                        end: endDate!,
                                      )
                                    : null,
                          );
                          if (range != null) {
                            setSheetState(() {
                              startDate = range.start;
                              endDate = range.end;
                            });
                          }
                        },
                        icon: const Icon(Icons.date_range_outlined),
                        label: Text(
                          startDate != null && endDate != null
                              ? '${DateFormatter.formatDate(startDate!, locale)} → ${DateFormatter.formatDate(endDate!, locale)}'
                              : 'assets.purchase_date'.tr(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          final parsedMin =
                              AppValidators.parseLocalizedDouble(minCtrl.text);
                          final parsedMax =
                              AppValidators.parseLocalizedDouble(maxCtrl.text);
                          cubit.setFilters(
                            condition: condition,
                            clearCondition: condition == null,
                            warrantyStatus: warrantyStatus,
                            clearWarrantyStatus: warrantyStatus == null,
                            minPrice: parsedMin,
                            clearMinPrice: parsedMin == null,
                            maxPrice: parsedMax,
                            clearMaxPrice: parsedMax == null,
                            purchaseStartDate: startDate,
                            clearPurchaseStartDate: startDate == null,
                            purchaseEndDate: endDate,
                            clearPurchaseEndDate: endDate == null,
                          );
                          Navigator.of(ctx).pop();
                        },
                        child: Text('common.apply'.tr()),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    minCtrl.dispose();
    maxCtrl.dispose();
  }
}

class _AssetListTile extends StatelessWidget {
  const _AssetListTile({
    required this.asset,
    required this.category,
    required this.warrantyStatus,
    required this.currencyCode,
    required this.localeCode,
    required this.onTap,
  });

  final AssetEntity asset;
  final CategoryEntity? category;
  final WarrantyStatus? warrantyStatus;
  final String currencyCode;
  final String localeCode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoryColor = category != null
        ? Color(category!.colorValue)
        : theme.colorScheme.primary;
    final hasImage = asset.imagePath != null &&
        asset.imagePath!.isNotEmpty &&
        File(asset.imagePath!).existsSync();

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: <Widget>[
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: categoryColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasImage
                ? Image.file(
                    File(asset.imagePath!),
                    fit: BoxFit.cover,
                    cacheWidth: 200,
                    cacheHeight: 200,
                    errorBuilder: (_, _, _) => Icon(
                      CategoryIconHelper.fromCodePoint(
                        category?.iconCodePoint ?? 0,
                      ),
                      color: categoryColor,
                      size: 28,
                    ),
                  )
                : Icon(
                    CategoryIconHelper.fromCodePoint(
                      category?.iconCodePoint ?? 0,
                    ),
                    color: categoryColor,
                    size: 28,
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  asset.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (category != null) category!.localizedName(localeCode),
                    if (asset.brand != null && asset.brand!.isNotEmpty)
                      asset.brand!,
                  ].join(' • '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      CurrencyFormatter.format(
                        asset.purchasePrice,
                        currencyCode: currencyCode,
                        localeCode: localeCode,
                      ),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    if (warrantyStatus != null)
                      _buildWarrantyBadge(warrantyStatus!),
                  ],
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  Widget _buildWarrantyBadge(WarrantyStatus status) {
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
}
