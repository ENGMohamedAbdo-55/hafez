import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/di/injection_container.dart';
import 'core/services/app_router.dart';
import 'core/services/app_services.dart';
import 'core/services/app_theme.dart';
import 'core/services/home_widget_service.dart';
import 'core/services/security_service.dart';
import 'features/assets/presentation/cubit/assets_cubit.dart';
import 'features/assets/presentation/cubit/assets_state.dart';
import 'features/dashboard/presentation/cubit/dashboard_cubit.dart';
import 'features/dashboard/presentation/cubit/dashboard_state.dart';
import 'features/documents/presentation/cubit/documents_cubit.dart';
import 'features/maintenance/presentation/cubit/maintenance_cubit.dart';
import 'features/maintenance/presentation/cubit/maintenance_state.dart';
import 'features/reminders/presentation/cubit/reminders_cubit.dart';
import 'features/reminders/presentation/cubit/reminders_state.dart';
import 'features/settings/domain/entities/app_settings_entity.dart';
import 'features/settings/presentation/cubit/settings_cubit.dart';
import 'features/settings/presentation/cubit/settings_state.dart';
import 'features/settings/presentation/pages/app_lock_page.dart';
import 'features/warranties/presentation/cubit/warranties_cubit.dart';
import 'features/warranties/presentation/cubit/warranties_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await configureDependencies();

  // Reconcile notifications against Hive records on every app launch.
  await sl<AppServices>().reconcileNotifications();
  await sl<HomeWidgetSyncService>().syncSnapshot();

  final settingsCubit = sl<SettingsCubit>();
  await settingsCubit.loadSettings();
  final initialLocale = Locale(settingsCubit.state.settings.localeCode);
  final hasStoredPin = await sl<SecurityGateway>().hasPin();
  final shouldLockInitially =
      settingsCubit.state.settings.pinEnabled && hasStoredPin;

  runApp(
    EasyLocalization(
      supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('ar'),
      startLocale: initialLocale,
      child: HafezApp(
        settingsCubit: settingsCubit,
        initiallyLocked: shouldLockInitially,
      ),
    ),
  );
}

class HafezApp extends StatefulWidget {
  const HafezApp({
    super.key,
    required this.settingsCubit,
    this.initiallyLocked = false,
  });

  final SettingsCubit settingsCubit;
  final bool initiallyLocked;

  @override
  State<HafezApp> createState() => _HafezAppState();
}

class _HafezAppState extends State<HafezApp> with WidgetsBindingObserver {
  late final GoRouter _router;
  late bool _isLocked;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.createRouter();
    _isLocked = widget.initiallyLocked;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final settings = widget.settingsCubit.state.settings;
    if (!settings.pinEnabled) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _pausedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final paused = _pausedAt;
      _pausedAt = null;
      if (paused != null) {
        final elapsed = DateTime.now().difference(paused).inSeconds;
        if (elapsed >= settings.lockTimeoutSeconds && mounted) {
          setState(() => _isLocked = true);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<SettingsCubit>.value(value: widget.settingsCubit),
        BlocProvider<DashboardCubit>(
          create: (_) => sl<DashboardCubit>()..loadDashboard(),
        ),
        BlocProvider<AssetsCubit>(
          create: (_) => sl<AssetsCubit>()..loadAssets(),
        ),
        BlocProvider<WarrantiesCubit>(
          create: (_) => sl<WarrantiesCubit>()..loadWarranties(),
        ),
        BlocProvider<MaintenanceCubit>(
          create: (_) => sl<MaintenanceCubit>()..loadMaintenance(),
        ),
        BlocProvider<RemindersCubit>(
          create: (_) => sl<RemindersCubit>()..loadReminders(),
        ),
        BlocProvider<DocumentsCubit>(
          create: (_) => sl<DocumentsCubit>()..loadDocuments(),
        ),
      ],
      child: MultiBlocListener(
        listeners: <BlocListener<dynamic, dynamic>>[
          BlocListener<AssetsCubit, AssetsState>(
            listenWhen: (prev, curr) => prev.assets != curr.assets,
            listener: (context, _) =>
                context.read<DashboardCubit>().loadDashboard(),
          ),
          BlocListener<WarrantiesCubit, WarrantiesState>(
            listenWhen: (prev, curr) => prev.warranties != curr.warranties,
            listener: (context, _) =>
                context.read<DashboardCubit>().loadDashboard(),
          ),
          BlocListener<MaintenanceCubit, MaintenanceState>(
            listenWhen: (prev, curr) => prev.records != curr.records,
            listener: (context, _) =>
                context.read<DashboardCubit>().loadDashboard(),
          ),
          BlocListener<RemindersCubit, RemindersState>(
            listenWhen: (prev, curr) => prev.reminders != curr.reminders,
            listener: (context, _) =>
                context.read<DashboardCubit>().loadDashboard(),
          ),
          BlocListener<DashboardCubit, DashboardState>(
            listenWhen: (prev, curr) => prev.summary != curr.summary,
            listener: (_, _) => sl<HomeWidgetSyncService>().syncSnapshot(),
          ),
        ],
        child: BlocBuilder<SettingsCubit, SettingsState>(
          builder: (context, settingsState) {
            final themeMode = switch (settingsState.settings.themePreference) {
              AppThemePreference.light => ThemeMode.light,
              AppThemePreference.dark => ThemeMode.dark,
              AppThemePreference.system => ThemeMode.system,
            };

            return MaterialApp.router(
              debugShowCheckedModeBanner: false,
              title: 'app.name'.tr(),
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              localizationsDelegates: context.localizationDelegates,
              supportedLocales: context.supportedLocales,
              locale: context.locale,
              routerConfig: _router,
              builder: (context, child) {
                if (_isLocked && settingsState.settings.pinEnabled) {
                  return AppLockPage(
                    biometricEnabled: settingsState.settings.biometricEnabled,
                    onUnlocked: () => setState(() => _isLocked = false),
                  );
                }
                return child ?? const SizedBox.shrink();
              },
            );
          },
        ),
      ),
    );
  }
}
