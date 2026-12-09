import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/helpers/date_formatter.dart';
import '../../../../core/utils/validators/app_validators.dart';
import '../../../assets/presentation/cubit/assets_cubit.dart';
import '../../domain/entities/warranty_entity.dart';
import '../cubit/warranties_cubit.dart';

class WarrantyFormPage extends StatefulWidget {
  const WarrantyFormPage({
    super.key,
    this.warrantyId,
    this.initialAssetId,
  });

  final String? warrantyId;
  final String? initialAssetId;

  @override
  State<WarrantyFormPage> createState() => _WarrantyFormPageState();
}

class _WarrantyFormPageState extends State<WarrantyFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _providerController = TextEditingController();
  final _invoiceController = TextEditingController();
  final _notesController = TextEditingController();

  WarrantyEntity? _editing;
  String? _selectedAssetId;
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 365));
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final warranties = context.read<WarrantiesCubit>().state.warranties;
    final assets = context.read<AssetsCubit>().state.assets;

    if (widget.warrantyId != null) {
      for (final w in warranties) {
        if (w.id == widget.warrantyId) {
          _editing = w;
          break;
        }
      }
    }

    if (_editing != null) {
      final w = _editing!;
      _selectedAssetId = w.assetId;
      _startDate = w.startDate;
      _endDate = w.endDate;
      _providerController.text = w.provider ?? '';
      _invoiceController.text = w.invoiceNumber ?? '';
      _notesController.text = w.notes ?? '';
    } else {
      _selectedAssetId = widget.initialAssetId ??
          (assets.isNotEmpty ? assets.first.id : null);
    }
  }

  @override
  void dispose() {
    _providerController.dispose();
    _invoiceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetsCubit>().state.assets;
    final locale = context.localeCode;
    final isEditing = _editing != null;

    if (assets.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('warranties.add_title'.tr())),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'warranties.no_assets_available'.tr(),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'warranties.edit_title'.tr() : 'warranties.add_title'.tr(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            DropdownButtonFormField<String>(
              initialValue: assets.any((a) => a.id == _selectedAssetId)
                  ? _selectedAssetId
                  : assets.first.id,
              decoration: InputDecoration(
                labelText: 'warranties.asset'.tr(),
                prefixIcon: const Icon(Icons.devices_other_outlined),
              ),
              items: assets.map((asset) {
                return DropdownMenuItem<String>(
                  value: asset.id,
                  child: Text(asset.name),
                );
              }).toList(),
              onChanged: isEditing
                  ? null
                  : (val) => setState(() => _selectedAssetId = val),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _pickDate(isStart: true),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'warranties.start_date'.tr(),
                        prefixIcon: const Icon(Icons.event_available_outlined),
                      ),
                      child: Text(DateFormatter.formatDate(_startDate, locale)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _pickDate(isStart: false),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'warranties.end_date'.tr(),
                        prefixIcon: const Icon(Icons.event_busy_outlined),
                      ),
                      child: Text(DateFormatter.formatDate(_endDate, locale)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _providerController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'warranties.provider'.tr(),
                hintText: 'warranties.provider_hint'.tr(),
                prefixIcon: const Icon(Icons.storefront_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _invoiceController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'warranties.invoice_number'.tr(),
                hintText: 'warranties.invoice_hint'.tr(),
                prefixIcon: const Icon(Icons.receipt_long_outlined),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'warranties.notes'.tr(),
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

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    if (_selectedAssetId == null) return;
    final dateErr = AppValidators.validateWarrantyDates(
      startDate: _startDate,
      endDate: _endDate,
    );
    if (dateErr != null) {
      context.showErrorSnackBar(dateErr.tr());
      return;
    }

    setState(() => _saving = true);
    final error = await context.read<WarrantiesCubit>().saveWarranty(
          existingId: _editing?.id,
          assetId: _selectedAssetId!,
          startDate: _startDate,
          endDate: _endDate,
          provider: _providerController.text,
          invoiceNumber: _invoiceController.text,
          notes: _notesController.text,
          existingCreatedAt: _editing?.createdAt,
        );
    if (!mounted) return;
    setState(() => _saving = false);

    if (error == null) {
      await context.read<AssetsCubit>().loadAssets();
      if (mounted) {
        context.showSuccessSnackBar('common.success_saved'.tr());
        context.pop();
      }
    } else {
      context.showErrorSnackBar(error.tr());
    }
  }
}
