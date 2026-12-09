import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/utils/constants/app_constants.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/widgets/app_card.dart';
import '../../../assets/presentation/cubit/assets_cubit.dart';
import '../../../warranties/presentation/cubit/warranties_cubit.dart';
import '../../domain/entities/document_entity.dart';
import '../cubit/documents_cubit.dart';

class DocumentFormPage extends StatefulWidget {
  const DocumentFormPage({
    super.key,
    this.documentId,
    this.initialAssetId,
    this.initialWarrantyId,
  });

  final String? documentId;
  final String? initialAssetId;
  final String? initialWarrantyId;

  @override
  State<DocumentFormPage> createState() => _DocumentFormPageState();
}

class _DocumentFormPageState extends State<DocumentFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();

  DocumentEntity? _editing;
  String? _selectedAssetId;
  String? _selectedWarrantyId;
  String _selectedType = AppConstants.documentTypes.first;
  String? _selectedFilePath;
  bool _isNewFile = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final docs = context.read<DocumentsCubit>().state.documents;
    if (widget.documentId != null) {
      for (final d in docs) {
        if (d.id == widget.documentId) {
          _editing = d;
          break;
        }
      }
    }

    if (_editing != null) {
      final d = _editing!;
      _nameController.text = d.name;
      _notesController.text = d.notes ?? '';
      _selectedAssetId = d.assetId;
      _selectedWarrantyId = d.warrantyId;
      _selectedType = d.type;
      _selectedFilePath = d.filePath;
      _isNewFile = false;
    } else {
      _selectedAssetId = widget.initialAssetId;
      _selectedWarrantyId = widget.initialWarrantyId;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetsCubit>().state.assets;
    final warranties = context.watch<WarrantiesCubit>().state.warranties;
    final isEditing = _editing != null;

    final filteredWarranties = _selectedAssetId == null
        ? warranties
        : warranties.where((w) => w.assetId == _selectedAssetId).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'documents.edit_title'.tr() : 'documents.add_title'.tr(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'documents.file_selected'.tr(),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _selectedFilePath != null
                        ? _selectedFilePath!
                            .replaceAll('\\', '/')
                            .split('/')
                            .last
                        : 'common.no_data'.tr(),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      OutlinedButton.icon(
                        onPressed: _pickFile,
                        icon: const Icon(Icons.attach_file_rounded, size: 18),
                        label: Text('documents.pick_file'.tr()),
                      ),
                      OutlinedButton.icon(
                        onPressed: _capturePhoto,
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: Text('documents.take_photo'.tr()),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'documents.name'.tr(),
                hintText: 'documents.name_hint'.tr(),
                prefixIcon: const Icon(Icons.description_outlined),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'validation.required'.tr(
                    namedArgs: <String, String>{'field': 'documents.name'.tr()},
                  );
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _selectedType,
              decoration: InputDecoration(
                labelText: 'documents.type'.tr(),
                prefixIcon: const Icon(Icons.category_outlined),
              ),
              items: AppConstants.documentTypes.map((type) {
                return DropdownMenuItem<String>(
                  value: type,
                  child: Text('documents.types.$type'.tr()),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedType = val);
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String?>(
              initialValue: assets.any((a) => a.id == _selectedAssetId)
                  ? _selectedAssetId
                  : null,
              decoration: InputDecoration(
                labelText: 'documents.asset'.tr(),
                prefixIcon: const Icon(Icons.devices_other_outlined),
              ),
              items: <DropdownMenuItem<String?>>[
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text('common.optional'.tr()),
                ),
                ...assets.map(
                  (a) => DropdownMenuItem<String?>(
                    value: a.id,
                    child: Text(a.name),
                  ),
                ),
              ],
              onChanged: (val) {
                setState(() {
                  _selectedAssetId = val;
                  if (_selectedWarrantyId != null &&
                      !warranties.any(
                        (w) => w.id == _selectedWarrantyId && w.assetId == val,
                      )) {
                    _selectedWarrantyId = null;
                  }
                });
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String?>(
              initialValue:
                  filteredWarranties.any((w) => w.id == _selectedWarrantyId)
                      ? _selectedWarrantyId
                      : null,
              decoration: InputDecoration(
                labelText: 'documents.warranty'.tr(),
                prefixIcon: const Icon(Icons.verified_user_outlined),
              ),
              items: <DropdownMenuItem<String?>>[
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text('common.optional'.tr()),
                ),
                ...filteredWarranties.map((w) {
                  final assetName = assets
                      .where((a) => a.id == w.assetId)
                      .map((a) => a.name)
                      .firstOrNull;
                  return DropdownMenuItem<String?>(
                    value: w.id,
                    child: Text(
                      [
                        ?assetName,
                        w.provider ?? w.invoiceNumber ?? 'warranties.title'.tr(),
                      ].join(' - '),
                    ),
                  );
                }),
              ],
              onChanged: (val) => setState(() => _selectedWarrantyId = val),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'documents.notes'.tr(),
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

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: AppConstants.supportedDocumentExtensions,
      );
      if (result == null || result.path == null) return;
      setState(() {
        _selectedFilePath = result.path;
        _isNewFile = true;
        if (_nameController.text.trim().isEmpty) {
          final base = result.name.replaceAll(RegExp(r'\.[^.]+$'), '');
          _nameController.text = base;
        }
      });
    } catch (_) {
      if (mounted) context.showErrorSnackBar('common.error_generic'.tr());
    }
  }

  Future<void> _capturePhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 85,
      );
      if (picked == null) return;
      setState(() {
        _selectedFilePath = picked.path;
        _isNewFile = true;
      });
    } catch (_) {
      if (mounted) context.showErrorSnackBar('common.error_generic'.tr());
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedFilePath == null) {
      context.showErrorSnackBar('documents.pick_file'.tr());
      return;
    }

    setState(() => _saving = true);
    final error = await context.read<DocumentsCubit>().saveDocument(
          existingId: _editing?.id,
          assetId: _selectedAssetId,
          warrantyId: _selectedWarrantyId,
          name: _nameController.text,
          type: _selectedType,
          sourceOrStoredFilePath: _selectedFilePath!,
          isNewFile: _isNewFile,
          notes: _notesController.text,
          existingAddedAt: _editing?.addedAt,
          previousFilePath: _editing?.filePath,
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
