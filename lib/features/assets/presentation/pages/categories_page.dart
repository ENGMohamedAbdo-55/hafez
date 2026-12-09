import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/constants/app_colors.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/widgets/app_card.dart';
import '../../../../core/utils/widgets/category_icon_helper.dart';
import '../../../../core/utils/widgets/confirm_dialog.dart';
import '../../../../core/utils/widgets/status_badge.dart';
import '../../domain/entities/category_entity.dart';
import '../cubit/assets_cubit.dart';
import '../cubit/assets_state.dart';

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.localeCode;
    return Scaffold(
      appBar: AppBar(title: Text('categories.title'.tr())),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCategoryDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: Text('categories.add_title'.tr()),
      ),
      body: BlocBuilder<AssetsCubit, AssetsState>(
        builder: (context, state) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: state.categories.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final cat = state.categories[index];
              final color = Color(cat.colorValue);
              return AppCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        CategoryIconHelper.fromCodePoint(cat.iconCodePoint),
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            cat.localizedName(locale),
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            locale == 'ar' ? cat.nameEn : cat.nameAr,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                    if (cat.isDefault)
                      StatusBadge(
                        label: 'categories.default_badge'.tr(),
                        color: AppColors.primary,
                      )
                    else ...<Widget>[
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () =>
                            _showCategoryDialog(context, existing: cat),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        onPressed: () => _deleteCategory(context, cat, locale),
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _deleteCategory(
    BuildContext context,
    CategoryEntity category,
    String locale,
  ) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'categories.delete_title'.tr(),
      message: 'categories.delete_message'.tr(
        namedArgs: <String, String>{'name': category.localizedName(locale)},
      ),
      confirmLabel: 'common.delete'.tr(),
    );
    if (!confirmed || !context.mounted) return;

    final errKey =
        await context.read<AssetsCubit>().deleteCategory(category.id);
    if (!context.mounted) return;
    if (errKey != null) {
      context.showErrorSnackBar(errKey.tr());
    } else {
      context.showSuccessSnackBar('common.success_deleted'.tr());
    }
  }

  Future<void> _showCategoryDialog(
    BuildContext context, {
    CategoryEntity? existing,
  }) async {
    final nameEnCtrl = TextEditingController(text: existing?.nameEn ?? '');
    final nameArCtrl = TextEditingController(text: existing?.nameAr ?? '');
    var selectedIcon = existing != null
        ? CategoryIconHelper.fromCodePoint(existing.iconCodePoint)
        : CategoryIconHelper.availableIcons.first;
    var selectedColor = existing != null
        ? Color(existing.colorValue)
        : AppColors.categoryPalette.first;
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(
                existing == null
                    ? 'categories.add_title'.tr()
                    : 'categories.edit_title'.tr(),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      TextFormField(
                        controller: nameArCtrl,
                        decoration: InputDecoration(
                          labelText: 'categories.name_ar'.tr(),
                        ),
                        validator: (v) {
                          if ((v == null || v.trim().isEmpty) &&
                              nameEnCtrl.text.trim().isEmpty) {
                            return 'validation.required'.tr(
                              namedArgs: <String, String>{
                                'field': 'categories.name_ar'.tr(),
                              },
                            );
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: nameEnCtrl,
                        decoration: InputDecoration(
                          labelText: 'categories.name_en'.tr(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'categories.color'.tr(),
                        style: Theme.of(ctx).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: AppColors.categoryPalette.map((color) {
                          final isSelected =
                              color.toARGB32() == selectedColor.toARGB32();
                          return GestureDetector(
                            onTap: () =>
                                setDialogState(() => selectedColor = color),
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: color,
                              child: isSelected
                                  ? const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 16,
                                    )
                                  : null,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'categories.icon'.tr(),
                        style: Theme.of(ctx).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: CategoryIconHelper.availableIcons.map((icon) {
                          final isSelected =
                              icon.codePoint == selectedIcon.codePoint;
                          return InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () =>
                                setDialogState(() => selectedIcon = icon),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? selectedColor.withValues(alpha: 0.16)
                                    : null,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected
                                      ? selectedColor
                                      : Theme.of(ctx).colorScheme.outline,
                                ),
                              ),
                              child: Icon(
                                icon,
                                size: 20,
                                color: isSelected ? selectedColor : null,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text('common.cancel'.tr()),
                ),
                FilledButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final ok = await context.read<AssetsCubit>().saveCategory(
                          existingId: existing?.id,
                          nameEn: nameEnCtrl.text,
                          nameAr: nameArCtrl.text,
                          iconCodePoint: selectedIcon.codePoint,
                          colorValue: selectedColor.toARGB32(),
                          isDefault: existing?.isDefault ?? false,
                          existingCreatedAt: existing?.createdAt,
                        );
                    if (ctx.mounted && ok) {
                      Navigator.of(ctx).pop();
                    }
                  },
                  child: Text('common.save'.tr()),
                ),
              ],
            );
          },
        );
      },
    );

    nameEnCtrl.dispose();
    nameArCtrl.dispose();
  }
}
