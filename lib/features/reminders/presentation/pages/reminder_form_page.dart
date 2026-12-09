import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/helpers/date_formatter.dart';
import '../../../assets/presentation/cubit/assets_cubit.dart';
import '../../domain/entities/reminder_entity.dart';
import '../cubit/reminders_cubit.dart';

class ReminderFormPage extends StatefulWidget {
  const ReminderFormPage({
    super.key,
    this.reminderId,
    this.initialAssetId,
  });

  final String? reminderId;
  final String? initialAssetId;

  @override
  State<ReminderFormPage> createState() => _ReminderFormPageState();
}

class _ReminderFormPageState extends State<ReminderFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  ReminderEntity? _editing;
  String? _selectedAssetId;
  late DateTime _scheduledDate;
  bool _isActive = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final reminders = context.read<RemindersCubit>().state.reminders;
    if (widget.reminderId != null) {
      for (final r in reminders) {
        if (r.id == widget.reminderId) {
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
      _scheduledDate = r.scheduledDate;
      _isActive = r.isActive;
    } else {
      _selectedAssetId = widget.initialAssetId;
      final now = DateTime.now();
      _scheduledDate = DateTime(now.year, now.month, now.day + 1, 9, 0);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assets = context.watch<AssetsCubit>().state.assets;
    final locale = context.localeCode;
    final isEditing = _editing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? 'reminders.edit_title'.tr() : 'reminders.add_title'.tr(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            TextFormField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'reminders.reminder_title'.tr(),
                hintText: 'reminders.title_hint'.tr(),
                prefixIcon: const Icon(Icons.notifications_outlined),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'validation.required'.tr(
                    namedArgs: <String, String>{
                      'field': 'reminders.reminder_title'.tr(),
                    },
                  );
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String?>(
              initialValue: assets.any((a) => a.id == _selectedAssetId)
                  ? _selectedAssetId
                  : null,
              decoration: InputDecoration(
                labelText: 'reminders.asset'.tr(),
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
              onChanged: (val) => setState(() => _selectedAssetId = val),
            ),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _pickDateTime,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'reminders.scheduled_date'.tr(),
                  prefixIcon: const Icon(Icons.schedule_rounded),
                ),
                child: Text(
                  DateFormatter.formatDateTime(_scheduledDate, locale),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('reminders.active_label'.tr()),
              value: _isActive,
              onChanged: (val) => setState(() => _isActive = val),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'reminders.description'.tr(),
                hintText: 'reminders.description_hint'.tr(),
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

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _scheduledDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledDate),
    );
    if (pickedTime == null) return;

    setState(() {
      _scheduledDate = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final error = await context.read<RemindersCubit>().saveReminder(
          existingId: _editing?.id,
          assetId: _selectedAssetId,
          title: _titleController.text,
          description: _descController.text,
          scheduledDate: _scheduledDate,
          isActive: _isActive,
          isCompleted: _editing?.isCompleted ?? false,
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
