/// Application route paths used by GoRouter.
abstract final class RouteConstants {
  static const String dashboard = '/';
  static const String assets = '/assets';
  static const String assetAdd = '/assets/add';
  static const String assetDetail = '/assets/detail/:id';
  static const String assetEdit = '/assets/edit/:id';
  static const String assetQrScanner = '/assets/scan-qr';
  static const String categories = '/categories';

  static const String warranties = '/warranties';
  static const String warrantyAdd = '/warranties/add';
  static const String warrantyEdit = '/warranties/edit/:id';

  static const String maintenance = '/maintenance';
  static const String maintenanceAdd = '/maintenance/add';
  static const String maintenanceEdit = '/maintenance/edit/:id';

  static const String reminders = '/reminders';
  static const String reminderAdd = '/reminders/add';
  static const String reminderEdit = '/reminders/edit/:id';

  static const String documents = '/documents';
  static const String documentAdd = '/documents/add';
  static const String documentEdit = '/documents/edit/:id';

  static const String analytics = '/analytics';
  static const String reports = '/reports';
  static const String backupRestore = '/settings/backup-restore';
  static const String settings = '/settings';
}
