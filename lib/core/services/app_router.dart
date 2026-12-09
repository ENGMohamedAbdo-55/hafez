import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/assets/presentation/pages/asset_detail_page.dart';
import '../../features/assets/presentation/pages/asset_form_page.dart';
import '../../features/assets/presentation/pages/assets_list_page.dart';
import '../../features/assets/presentation/pages/categories_page.dart';
import '../../features/assets/presentation/pages/qr_scanner_page.dart';
import '../../features/dashboard/presentation/pages/analytics_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/dashboard/presentation/pages/reports_page.dart';
import '../../features/documents/presentation/pages/document_form_page.dart';
import '../../features/documents/presentation/pages/documents_page.dart';
import '../../features/maintenance/presentation/pages/maintenance_form_page.dart';
import '../../features/maintenance/presentation/pages/maintenance_page.dart';
import '../../features/reminders/presentation/pages/reminder_form_page.dart';
import '../../features/reminders/presentation/pages/reminders_page.dart';
import '../../features/settings/presentation/pages/backup_restore_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/warranties/presentation/pages/warranties_page.dart';
import '../../features/warranties/presentation/pages/warranty_form_page.dart';
import '../utils/constants/route_constants.dart';

/// Centralized GoRouter configuration with 4-tab main navigation shell.
abstract final class AppRouter {
  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');

  static GoRouter createRouter() {
    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: RouteConstants.dashboard,
      routes: <RouteBase>[
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return _MainNavigationShell(navigationShell: navigationShell);
          },
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: RouteConstants.dashboard,
                  builder: (context, state) => const DashboardPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: RouteConstants.assets,
                  builder: (context, state) => const AssetsListPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: RouteConstants.reminders,
                  builder: (context, state) => const RemindersPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: RouteConstants.settings,
                  builder: (context, state) => const SettingsPage(),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.assetAdd,
          builder: (context, state) => const AssetFormPage(),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.assetEdit,
          builder: (context, state) => AssetFormPage(
            assetId: state.pathParameters['id'],
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.assetDetail,
          builder: (context, state) => AssetDetailPage(
            assetId: state.pathParameters['id'] ?? '',
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.categories,
          builder: (context, state) => const CategoriesPage(),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.warranties,
          builder: (context, state) => const WarrantiesPage(),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.warrantyAdd,
          builder: (context, state) => WarrantyFormPage(
            initialAssetId: state.uri.queryParameters['assetId'],
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.warrantyEdit,
          builder: (context, state) => WarrantyFormPage(
            warrantyId: state.pathParameters['id'],
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.maintenance,
          builder: (context, state) => const MaintenancePage(),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.maintenanceAdd,
          builder: (context, state) => MaintenanceFormPage(
            initialAssetId: state.uri.queryParameters['assetId'],
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.maintenanceEdit,
          builder: (context, state) => MaintenanceFormPage(
            maintenanceId: state.pathParameters['id'],
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.reminderAdd,
          builder: (context, state) => ReminderFormPage(
            initialAssetId: state.uri.queryParameters['assetId'],
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.reminderEdit,
          builder: (context, state) => ReminderFormPage(
            reminderId: state.pathParameters['id'],
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.assetQrScanner,
          builder: (context, state) => const QrScannerPage(),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.documents,
          builder: (context, state) => const DocumentsPage(),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.documentAdd,
          builder: (context, state) => DocumentFormPage(
            initialAssetId: state.uri.queryParameters['assetId'],
            initialWarrantyId: state.uri.queryParameters['warrantyId'],
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.documentEdit,
          builder: (context, state) => DocumentFormPage(
            documentId: state.pathParameters['id'],
          ),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.analytics,
          builder: (context, state) => const AnalyticsPage(),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.reports,
          builder: (context, state) => const ReportsPage(),
        ),
        GoRoute(
          parentNavigatorKey: rootNavigatorKey,
          path: RouteConstants.backupRestore,
          builder: (context, state) => const BackupRestorePage(),
        ),
      ],
    );
  }
}

class _MainNavigationShell extends StatelessWidget {
  const _MainNavigationShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: <NavigationDestination>[
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard_rounded),
            label: 'nav.dashboard'.tr(),
          ),
          NavigationDestination(
            icon: const Icon(Icons.devices_other_outlined),
            selectedIcon: const Icon(Icons.devices_other_rounded),
            label: 'nav.assets'.tr(),
          ),
          NavigationDestination(
            icon: const Icon(Icons.notifications_none_rounded),
            selectedIcon: const Icon(Icons.notifications_rounded),
            label: 'nav.reminders'.tr(),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: 'nav.settings'.tr(),
          ),
        ],
      ),
    );
  }
}
