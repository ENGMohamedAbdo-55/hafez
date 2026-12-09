import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/services/file_storage_service.dart';
import '../../../../core/utils/constants/app_constants.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/helpers/date_formatter.dart';
import '../../../../core/utils/validators/app_validators.dart';
import '../../../../core/utils/widgets/category_icon_helper.dart';
import '../../domain/entities/asset_entity.dart';
import '../cubit/assets_cubit.dart';

class AssetFormPage extends StatefulWidget {
  const AssetFormPage({super.key, this.assetId});

  final String? assetId;

  @override
  State<AssetFormPage> createState() => _AssetFormPageState();
}

class _AssetFormPageState extends State<AssetFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _serialController = TextEditingController();
  final _priceController = TextEditingController();
  final _notesController = TextEditingController();

  AssetEntity? _editingAsset;
  String? _selectedCategoryId;
  String _selectedCondition = AppConstants.assetConditions.first;
  DateTime _purchaseDate = DateTime.now();
  String? _imagePath;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final state = context.read<AssetsCubit>().state;
    if (widget.assetId != null) {
      for (final asset in state.assets) {
        if (asset.id == widget.assetId) {
          _editingAsset = asset;
          break;
        }
      }
    }

    if (_editingAsset != null) {
      final a = _editingAsset!;
      _nameController.text = a.name;
      _brandController.text = a.brand ?? '';
      _modelController.text = a.model ?? '';
      _serialController.text = a.serialNumber ?? '';
      _priceController.text = a.purchasePrice.toStringAsFixed(
        a.purchasePrice % 1 == 0 ? 0 : 2,
      );
      _notesController.text = a.notes ?? '';
      _selectedCategoryId = a.categoryId;
      _selectedCondition = a.condition;
      _purchaseDate = a.purchaseDate;
      _imagePath = a.imagePath;
    } else if (state.categories.isNotEmpty) {
      _selectedCategoryId = state.categories.first.id;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _serialController.dispose();
    _priceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assetsState = context.watch<AssetsCubit>().state;
    final categories = assetsState.categories;
    final locale = context.localeCode;
    final isEditing = _editingAsset != null;

    if (_selectedCategoryId == null && categories.isNotEmpty) {
      _selectedCategoryId = categories.first.id;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'assets.edit_title'.tr() : 'assets.add_title'.tr(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            _buildImagePickerSection(context),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'assets.name'.tr(),
                hintText: 'assets.name_hint'.tr(),
                prefixIcon: const Icon(Icons.inventory_2_outlined),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'validation.required'.tr(
                    namedArgs: <String, String>{'field': 'assets.name'.tr()},
                  );
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: categories.any((c) => c.id == _selectedCategoryId)
                  ? _selectedCategoryId
                  : (categories.isNotEmpty ? categories.first.id : null),
              decoration: InputDecoration(
                labelText: 'assets.category'.tr(),
                prefixIcon: const Icon(Icons.category_outlined),
              ),
              items: categories.map((cat) {
                return DropdownMenuItem<String>(
                  value: cat.id,
                  child: Row(
                    children: <Widget>[
                      Icon(
                        CategoryIconHelper.fromCodePoint(cat.iconCodePoint),
                        size: 18,
                        color: Color(cat.colorValue),
                      ),
                      const SizedBox(width: 8),
                      Text(cat.localizedName(locale)),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (val) => setState(() => _selectedCategoryId = val),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    controller: _brandController,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'assets.brand'.tr(),
                      hintText: 'assets.brand_hint'.tr(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _modelController,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'assets.model'.tr(),
                      hintText: 'assets.model_hint'.tr(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _serialController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'assets.serial_number'.tr(),
                hintText: 'assets.serial_hint'.tr(),
                prefixIcon: const Icon(Icons.qr_code_2_rounded),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    controller: _priceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'assets.purchase_price'.tr(),
                      prefixIcon: const Icon(Icons.payments_outlined),
                    ),
                    validator: (val) {
                      final errKey = AppValidators.validateNonNegativeNumber(val);
                      return errKey?.tr();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedCondition,
                    decoration: InputDecoration(
                      labelText: 'assets.condition'.tr(),
                    ),
                    items: AppConstants.assetConditions.map((cond) {
                      return DropdownMenuItem<String>(
                        value: cond,
                        child: Text('assets.conditions.$cond'.tr()),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedCondition = val);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _pickPurchaseDate,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'assets.purchase_date'.tr(),
                  prefixIcon: const Icon(Icons.calendar_today_outlined),
                ),
                child: Text(DateFormatter.formatDate(_purchaseDate, locale)),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'assets.notes'.tr(),
                hintText: 'assets.notes_hint'.tr(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('common.save'.tr()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImagePickerSection(BuildContext context) {
    final theme = Theme.of(context);
    final exists =
        _imagePath != null && _imagePath!.isNotEmpty && File(_imagePath!).existsSync();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: exists
                ? Image.file(
                    File(_imagePath!),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.broken_image_outlined,
                      color: theme.colorScheme.error,
                    ),
                  )
                : Icon(
                    Icons.photo_camera_outlined,
                    size: 32,
                    color: theme.colorScheme.primary,
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 18),
                  label: Text('assets.pick_gallery'.tr()),
                ),
                OutlinedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: Text('assets.pick_camera'.tr()),
                ),
                if (_imagePath != null)
                  TextButton.icon(
                    onPressed: () => setState(() => _imagePath = null),
                    icon: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: theme.colorScheme.error,
                    ),
                    label: Text(
                      'assets.remove_image'.tr(),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      final savedPath =
          await sl<FileStorageService>().saveAssetImage(picked.path);
      if (mounted) {
        setState(() => _imagePath = savedPath);
      }
    } catch (e) {
      if (mounted) {
        context.showErrorSnackBar('common.error_generic'.tr());
      }
    }
  }

  Future<void> _pickPurchaseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _purchaseDate,
      firstDate: DateTime(1990),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() => _purchaseDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) return;

    final price = AppValidators.parseLocalizedDouble(_priceController.text) ?? 0;

    setState(() => _saving = true);
    final oldImagePath = _editingAsset?.imagePath;

    final ok = await context.read<AssetsCubit>().saveAsset(
          existingId: _editingAsset?.id,
          name: _nameController.text,
          categoryId: _selectedCategoryId!,
          brand: _brandController.text,
          model: _modelController.text,
          serialNumber: _serialController.text,
          purchasePrice: price,
          purchaseDate: _purchaseDate,
          condition: _selectedCondition,
          notes: _notesController.text,
          imagePath: _imagePath,
          existingCreatedAt: _editingAsset?.createdAt,
        );

    if (ok && oldImagePath != null && oldImagePath != _imagePath) {
      await sl<FileStorageService>().deleteFileIfExists(oldImagePath);
    }

    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      context.showSuccessSnackBar('common.success_saved'.tr());
      context.pop();
    } else {
      context.showErrorSnackBar('common.error_generic'.tr());
    }
  }
}
