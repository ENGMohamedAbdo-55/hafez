import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/helpers/date_formatter.dart';
import '../../../../core/utils/validators/app_validators.dart';
import '../../../assets/presentation/cubit/assets_cubit.dart';
import '../../domain/entities/maintenance_entity.dart';
import '../cubit/maintenance_cubit.dart';

class MaintenanceFormPage extends StatefulWidget {
  const MaintenanceFormPage({
    super.key,
    this.maintenanceId,
    this.initialAssetId,
  });

  final String? maintenanceId;
  final String? initialAssetId;

  @override
  State<MaintenanceFormPage> createState() => _MaintenanceFormPageState();
}

class _MaintenanceFormPageState extends State<MaintenanceFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _costController = TextEditingController(text: '0');
  final _serviceCenterController = TextEditingController();
  final _partsController = TextEditingController();

  MaintenanceEntity? _editing;
  String? _selectedAssetId;
  DateTime _maintenanceDate = DateTime.now();
  DateTime? _nextMaintenanceDate;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final records = context.read<MaintenanceCubit>().state.records;
    final assets = context.read<AssetsCubit>().state.assets;

    if (widget.maintenanceId != null) {
      for (final r in records) {
        if (r.id == widget.maintenanceId) {
          _editing = r;
          break;
        }
      }
    }

    if (_editing != null) {
      final r = _editing!;
      _selectedAssetId = r.assetId;
      _titleController.text = r.title;
      _descController.text = r.description;
      _costController.text = r.cost.toStringAsFixed(r.cost % 1 == 0 ? 0 : 2);
      _serviceCenterController.text = r.serviceCenter ?? '';
      _partsController.text = r.replacedParts ?? '';
      _maintenanceDate = r.maintenanceDate;
      _nextMaintenanceDate = r.nextMaintenanceDate;
    } else {
      _selectedAssetId = widget.initialAssetId ??
          (assets.isNotEmpty ? assets.first.id : null);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _costController.dispose();
    _serviceCenterController.dispose();
    _partsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetsCubit>().state.assets;
    final locale = context.localeCode;
    final isEditing = _editing != null;

    if (assets.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text('maintenance.add_title'.tr())),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'maintenance.no_assets_available'.tr(),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing
              ? 'maintenance.edit_title'.tr()
              : 'maintenance.add_title'.tr(),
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
                labelText: 'maintenance.asset'.tr(),
                prefixIcon: const Icon(Icons.devices_other_outlined),
              ),
              items: assets.map((asset) {
                return DropdownMenuItem<String>(
                  value: asset.id,
                  child: Text(asset.name),
                );
              }).toList(),
              onChanged: (val) => setState(() => _selectedAssetId = val),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'maintenance.record_title'.tr(),
                hintText: 'maintenance.title_hint'.tr(),
                prefixIcon: const Icon(Icons.build_outlined),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'validation.required'.tr(
                    namedArgs: <String, String>{
                      'field': 'maintenance.record_title'.tr(),
                    },
                  );
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    controller: _costController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'maintenance.cost'.tr(),
                      prefixIcon: const Icon(Icons.payments_outlined),
                    ),
                    validator: (val) =>
                        AppValidators.validateNonNegativeNumber(val)?.tr(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _pickMaintenanceDate,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'maintenance.date'.tr(),
                        prefixIcon: const Icon(Icons.calendar_today_outlined),
                      ),
                      child: Text(
                        DateFormatter.formatDate(_maintenanceDate, locale),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _serviceCenterController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'maintenance.service_center'.tr(),
                hintText: 'maintenance.service_center_hint'.tr(),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _partsController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'maintenance.replaced_parts'.tr(),
                hintText: 'maintenance.replaced_parts_hint'.tr(),
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _pickNextMaintenanceDate,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'maintenance.next_date'.tr(),
                  prefixIcon: const Icon(Icons.event_repeat_outlined),
                  suffixIcon: _nextMaintenanceDate != null
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () =>
                              setState(() => _nextMaintenanceDate = null),
                        )
                      : null,
                ),
                child: Text(
                  _nextMaintenanceDate != null
                      ? DateFormatter.formatDate(_nextMaintenanceDate!, locale)
                      : 'common.optional'.tr(),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'maintenance.description'.tr(),
                hintText: 'maintenance.description_hint'.tr(),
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

  Future<void> _pickMaintenanceDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _maintenanceDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null) {
      setState(() => _maintenanceDate = picked);
    }
  }

  Future<void> _pickNextMaintenanceDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextMaintenanceDate ??
          _maintenanceDate.add(const Duration(days: 180)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _nextMaintenanceDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _selectedAssetId == null) return;
    final cost = AppValidators.parseLocalizedDouble(_costController.text) ?? 0;

    setState(() => _saving = true);
    final error = await context.read<MaintenanceCubit>().saveMaintenance(
          existingId: _editing?.id,
          assetId: _selectedAssetId!,
          title: _titleController.text,
          description: _descController.text,
          cost: cost,
          maintenanceDate: _maintenanceDate,
          serviceCenter: _serviceCenterController.text,
          replacedParts: _partsController.text,
          nextMaintenanceDate: _nextMaintenanceDate,
          existingCreatedAt: _editing?.createdAt,
        );
    if (!mounted) return;
    setState(() => _saving = false);

    if (error == null) {
      context.showSuccessSnackBar('common.success_saved'.tr());
      context.pop();
    } else {
      context.showErrorSnackBar(error.tr());
    }
  }
}
