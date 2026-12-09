import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/services/backup_service.dart';
import '../../../../core/utils/constants/app_constants.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/widgets/app_card.dart';
import '../../../../core/utils/widgets/confirm_dialog.dart';
import '../../../assets/presentation/cubit/assets_cubit.dart';
import '../../../dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../../documents/presentation/cubit/documents_cubit.dart';
import '../../../maintenance/presentation/cubit/maintenance_cubit.dart';
import '../../../reminders/presentation/cubit/reminders_cubit.dart';
import '../../../warranties/presentation/cubit/warranties_cubit.dart';
import '../cubit/settings_cubit.dart';

class BackupRestorePage extends StatefulWidget {
  const BackupRestorePage({super.key});

  @override
  State<BackupRestorePage> createState() => _BackupRestorePageState();
}

class _BackupRestorePageState extends State<BackupRestorePage> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('backup.title'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.backup_outlined,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'backup.export_title'.tr(),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'backup.export_subtitle'.tr(),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _busy ? null : _exportBackup,
                  icon: const Icon(Icons.download_rounded),
                  label: Text('backup.export_title'.tr()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color:
                            theme.colorScheme.secondary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.restore_page_outlined,
                        color: theme.colorScheme.secondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'backup.import_title'.tr(),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'backup.import_subtitle'.tr(),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _busy ? null : _importBackup,
                  icon: const Icon(Icons.upload_file_rounded),
                  label: Text('backup.import_title'.tr()),
                ),
              ],
            ),
          ),
          if (_busy) ...<Widget>[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }

  Future<void> _exportBackup() async {
    setState(() => _busy = true);
    final result = await sl<BackupService>().createBackupBytes();
    if (!mounted) return;

    await result.fold(
      (failure) async {
        setState(() => _busy = false);
        context.showErrorSnackBar(
          'backup.export_failed'.tr(
            namedArgs: <String, String>{'error': failure.message},
          ),
        );
      },
      (bytes) async {
        try {
          final timestamp = DateTime.now()
              .toIso8601String()
              .replaceAll(':', '-')
              .split('.')
              .first;
          final savedUri = await FilePicker.saveFile(
            dialogTitle: 'backup.export_title'.tr(),
            fileName: 'hafez_backup_$timestamp.${AppConstants.backupFileExtension}',
            bytes: bytes,
            mimeType: 'application/zip',
          );
          if (!mounted) return;
          setState(() => _busy = false);
          if (savedUri != null) {
            context.showSuccessSnackBar(
              'backup.export_success'.tr(
                namedArgs: <String, String>{'path': savedUri.toString()},
              ),
            );
          }
        } catch (e) {
          if (!mounted) return;
          setState(() => _busy = false);
          context.showErrorSnackBar(
            'backup.export_failed'.tr(
              namedArgs: <String, String>{'error': e.toString()},
            ),
          );
        }
      },
    );
  }

  Future<void> _importBackup() async {
    try {
      final picked = await FilePicker.pickFile(type: FileType.any);
      if (picked == null || picked.path == null || !mounted) return;

      final confirmed = await showConfirmDialog(
        context: context,
        title: 'backup.restore_confirm_title'.tr(),
        message: 'backup.restore_confirm_message'.tr(),
        confirmLabel: 'common.confirm'.tr(),
      );
      if (!confirmed || !mounted) return;

      setState(() => _busy = true);
      final res = await sl<BackupService>().restoreFromFile(picked.path!);
      if (!mounted) return;

      await res.fold(
        (failure) async {
          setState(() => _busy = false);
          final msg = failure.message.startsWith('backup.')
              ? failure.message.tr()
              : 'backup.restore_failed'.tr(
                  namedArgs: <String, String>{'error': failure.message},
                );
          context.showErrorSnackBar(msg);
        },
        (_) async {
          await Future.wait<void>(<Future<void>>[
            context.read<SettingsCubit>().loadSettings(),
            context.read<AssetsCubit>().loadAssets(),
            context.read<WarrantiesCubit>().loadWarranties(),
            context.read<MaintenanceCubit>().loadMaintenance(),
            context.read<RemindersCubit>().loadReminders(),
            context.read<DocumentsCubit>().loadDocuments(),
            context.read<DashboardCubit>().loadDashboard(),
          ]);
          if (!mounted) return;
          setState(() => _busy = false);
          final newLocale =
              context.read<SettingsCubit>().state.settings.localeCode;
          await context.setLocale(Locale(newLocale));
          if (mounted) {
            context.showSuccessSnackBar('backup.restore_success'.tr());
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        context.showErrorSnackBar(
          'backup.restore_failed'.tr(
            namedArgs: <String, String>{'error': e.toString()},
          ),
        );
      }
    }
  }
}
