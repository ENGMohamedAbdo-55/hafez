import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/services/security_service.dart';
import '../../../../core/utils/constants/app_constants.dart';
import '../../../../core/utils/constants/route_constants.dart';
import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/validators/app_validators.dart';
import '../../../../core/utils/widgets/app_card.dart';
import '../../../../core/utils/widgets/confirm_dialog.dart';
import '../../../assets/presentation/cubit/assets_cubit.dart';
import '../../../dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../../documents/presentation/cubit/documents_cubit.dart';
import '../../../maintenance/presentation/cubit/maintenance_cubit.dart';
import '../../../reminders/presentation/cubit/reminders_cubit.dart';
import '../../../warranties/presentation/cubit/warranties_cubit.dart';
import '../../domain/entities/app_settings_entity.dart';
import '../cubit/settings_cubit.dart';
import '../cubit/settings_state.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _appVersion = '1.0.0';

  @override
  void initState() {
    super.initState();
    _loadVersion();
    context.read<SettingsCubit>().refreshStorageStats();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) {
        setState(() => _appVersion = '${info.version} (${info.buildNumber})');
      }
    } catch (_) {
      // Fallback version kept
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('settings.title'.tr())),
      body: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) {
          final settings = state.settings;
          final cubit = context.read<SettingsCubit>();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: <Widget>[
              _SectionTitle('settings.appearance'.tr()),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    ListTile(
                      leading: const Icon(Icons.palette_outlined),
                      title: Text('settings.theme'.tr()),
                      subtitle: Text(_themeLabel(settings.themePreference)),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _pickTheme(context, settings.themePreference),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.language_rounded),
                      title: Text('settings.language'.tr()),
                      subtitle: Text(
                        settings.localeCode == 'ar'
                            ? 'settings.lang_ar'.tr()
                            : 'settings.lang_en'.tr(),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _pickLanguage(context, settings.localeCode),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.payments_outlined),
                      title: Text('settings.currency'.tr()),
                      subtitle: Text(settings.currencyCode),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _pickCurrency(context, settings.currencyCode),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              _SectionTitle('settings.notifications'.tr()),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    SwitchListTile(
                      secondary: const Icon(Icons.notifications_active_outlined),
                      title: Text('settings.enable_notifications'.tr()),
                      value: settings.notificationsEnabled,
                      onChanged: (val) => cubit.updateNotificationsEnabled(val),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.verified_user_outlined),
                      title: Text('settings.warranty_notifications'.tr()),
                      value: settings.warrantyNotificationsEnabled,
                      onChanged: settings.notificationsEnabled
                          ? (val) => cubit.updateWarrantyNotifications(val)
                          : null,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.build_outlined),
                      title: Text('settings.maintenance_notifications'.tr()),
                      value: settings.maintenanceNotificationsEnabled,
                      onChanged: settings.notificationsEnabled
                          ? (val) => cubit.updateMaintenanceNotifications(val)
                          : null,
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.alarm_outlined),
                      title: Text('settings.reminder_notifications'.tr()),
                      value: settings.reminderNotificationsEnabled,
                      onChanged: settings.notificationsEnabled
                          ? (val) => cubit.updateReminderNotifications(val)
                          : null,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.timer_outlined),
                      title: Text('settings.warranty_days_before'.tr()),
                      subtitle: Text('${settings.warrantyReminderDaysBefore}'),
                      onTap: () => _pickWarrantyDays(
                        context,
                        settings.warrantyReminderDaysBefore,
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.security_update_good_outlined),
                      title: Text('settings.request_permission'.tr()),
                      onTap: () async {
                        await cubit.requestNotificationPermission();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              _SectionTitle('settings.data_management'.tr()),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    ListTile(
                      leading: const Icon(Icons.backup_outlined),
                      title: Text('settings.backup_restore'.tr()),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push(RouteConstants.backupRestore),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.storage_outlined),
                      title: Text('settings.storage_info'.tr()),
                      subtitle: Text(
                        'settings.storage_summary'.tr(
                          namedArgs: <String, String>{
                            'files': '${state.storageStats.fileCount}',
                            'size': state.storageStats.formattedSize,
                          },
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        Icons.delete_forever_outlined,
                        color: theme.colorScheme.error,
                      ),
                      title: Text(
                        'settings.clear_data'.tr(),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                      onTap: () => _confirmClearData(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              _SectionTitle('settings.security'.tr()),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    SwitchListTile(
                      secondary: const Icon(Icons.pin_outlined),
                      title: Text('settings.pin_lock'.tr()),
                      value: settings.pinEnabled,
                      onChanged: (enabled) => _togglePinLock(context, enabled),
                    ),
                    if (settings.pinEnabled) ...<Widget>[
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.password_outlined),
                        title: Text('settings.change_pin'.tr()),
                        onTap: () => _showSetPinDialog(context),
                      ),
                      const Divider(height: 1),
                      SwitchListTile(
                        secondary: const Icon(Icons.fingerprint_rounded),
                        title: Text('settings.biometric_lock'.tr()),
                        value: settings.biometricEnabled,
                        onChanged: (enabled) =>
                            _toggleBiometric(context, enabled),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.lock_clock_outlined),
                        title: Text('settings.pin_recovery_note'.tr()),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),

              _SectionTitle('settings.about'.tr()),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    ListTile(
                      leading: const Icon(Icons.info_outline_rounded),
                      title: Text('app.name'.tr()),
                      subtitle: Text('app.subtitle'.tr()),
                      trailing: Text(_appVersion),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.privacy_tip_outlined),
                      title: Text('settings.privacy_title'.tr()),
                      subtitle: Text(
                        'settings.privacy_body'.tr(),
                        maxLines: 3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _themeLabel(AppThemePreference pref) {
    return switch (pref) {
      AppThemePreference.system => 'settings.theme_system'.tr(),
      AppThemePreference.light => 'settings.theme_light'.tr(),
      AppThemePreference.dark => 'settings.theme_dark'.tr(),
    };
  }

  Future<void> _pickTheme(
    BuildContext context,
    AppThemePreference current,
  ) async {
    final cubit = context.read<SettingsCubit>();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: AppThemePreference.values.map((pref) {
            return ListTile(
              leading: Icon(
                current == pref
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                color: current == pref
                    ? Theme.of(ctx).colorScheme.primary
                    : null,
              ),
              title: Text(_themeLabel(pref)),
              onTap: () {
                cubit.updateTheme(pref);
                Navigator.of(ctx).pop();
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _pickLanguage(BuildContext context, String currentLocale) async {
    final cubit = context.read<SettingsCubit>();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: Icon(
                currentLocale == 'ar'
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
              ),
              title: Text('settings.lang_ar'.tr()),
              onTap: () async {
                Navigator.of(ctx).pop();
                await context.setLocale(const Locale('ar'));
                await cubit.updateLocale('ar');
              },
            ),
            ListTile(
              leading: Icon(
                currentLocale == 'en'
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
              ),
              title: Text('settings.lang_en'.tr()),
              onTap: () async {
                Navigator.of(ctx).pop();
                await context.setLocale(const Locale('en'));
                await cubit.updateLocale('en');
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCurrency(
    BuildContext context,
    String currentCurrency,
  ) async {
    final cubit = context.read<SettingsCubit>();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: AppConstants.supportedCurrencies.map((code) {
            final key = 'settings.currency_${code.toLowerCase()}';
            return ListTile(
              leading: Icon(
                currentCurrency == code
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
              ),
              title: Text(key.tr()),
              onTap: () {
                cubit.updateCurrency(code);
                Navigator.of(ctx).pop();
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _pickWarrantyDays(BuildContext context, int currentDays) async {
    final cubit = context.read<SettingsCubit>();
    const options = <int>[7, 14, 30];
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: options.map((days) {
            return ListTile(
              leading: Icon(
                currentDays == days
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
              ),
              title: Text('$days'),
              onTap: () {
                cubit.updateWarrantyDaysBefore(days);
                Navigator.of(ctx).pop();
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  Future<void> _confirmClearData(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'settings.clear_data_title'.tr(),
      message: 'settings.clear_data_message'.tr(),
      confirmLabel: 'common.delete'.tr(),
    );
    if (!confirmed || !context.mounted) return;

    final ok = await context.read<SettingsCubit>().clearAllData();
    if (!context.mounted) return;
    if (ok) {
      await Future.wait<void>(<Future<void>>[
        context.read<AssetsCubit>().loadAssets(),
        context.read<WarrantiesCubit>().loadWarranties(),
        context.read<MaintenanceCubit>().loadMaintenance(),
        context.read<RemindersCubit>().loadReminders(),
        context.read<DocumentsCubit>().loadDocuments(),
        context.read<DashboardCubit>().loadDashboard(),
      ]);
      if (context.mounted) {
        context.showSuccessSnackBar('settings.clear_data_success'.tr());
      }
    }
  }

  Future<void> _togglePinLock(BuildContext context, bool enable) async {
    final cubit = context.read<SettingsCubit>();
    if (enable) {
      await _showSetPinDialog(context);
    } else {
      await sl<SecurityGateway>().clearPin();
      await cubit.updateSecurityPreferences(
        pinEnabled: false,
        biometricEnabled: false,
      );
    }
  }

  Future<void> _toggleBiometric(BuildContext context, bool enable) async {
    final cubit = context.read<SettingsCubit>();
    if (!enable) {
      await cubit.updateSecurityPreferences(biometricEnabled: false);
      return;
    }
    final available = await sl<SecurityGateway>().isBiometricAvailable();
    if (!context.mounted) return;
    if (!available) {
      context.showErrorSnackBar('common.no_data'.tr());
      return;
    }
    final ok = await sl<SecurityGateway>().authenticateWithBiometrics(
      localizedReason: 'settings.unlock_subtitle'.tr(),
    );
    if (ok && context.mounted) {
      await cubit.updateSecurityPreferences(biometricEnabled: true);
    }
  }

  Future<void> _showSetPinDialog(BuildContext context) async {
    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final cubit = context.read<SettingsCubit>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('settings.set_pin'.tr()),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextFormField(
                controller: pinCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: 'settings.enter_pin'.tr(),
                  counterText: '',
                ),
                validator: (v) => AppValidators.validatePin(v)?.tr(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: confirmCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: InputDecoration(
                  labelText: 'settings.confirm_pin'.tr(),
                  counterText: '',
                ),
                validator: (v) {
                  if (v != pinCtrl.text) {
                    return 'validation.pin_mismatch'.tr();
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Text(
                'settings.pin_recovery_note'.tr(),
                style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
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
              await sl<SecurityGateway>().setPin(pinCtrl.text.trim());
              await cubit.updateSecurityPreferences(pinEnabled: true);
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
                context.showSuccessSnackBar('common.success_saved'.tr());
              }
            },
            child: Text('common.save'.tr()),
          ),
        ],
      ),
    );

    pinCtrl.dispose();
    confirmCtrl.dispose();
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
