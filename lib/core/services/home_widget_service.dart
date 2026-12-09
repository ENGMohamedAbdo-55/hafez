import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../../features/dashboard/domain/usecases/get_dashboard_summary_usecase.dart';
import '../../features/maintenance/domain/repositories/maintenance_repository.dart';
import '../utils/helpers/warranty_calculator.dart';
import 'file_storage_service.dart';

/// Generates a structured JSON summary snapshot of upcoming maintenance,
/// expiring warranties, and active reminders for platform home-screen widgets.
class HomeWidgetSyncService {
  HomeWidgetSyncService({
    required this._getDashboardSummary,
    required this._maintenanceRepository,
    required this._fileStorageService,
  });

  final GetDashboardSummaryUseCase _getDashboardSummary;
  final MaintenanceRepository _maintenanceRepository;
  final FileStorageService _fileStorageService;

  Future<void> syncSnapshot() async {
    try {
      final summaryRes = await _getDashboardSummary();
      final mntRes = await _maintenanceRepository.getMaintenanceList();

      final summary = summaryRes.fold((_) => null, (s) => s);
      if (summary == null) return;

      final today = WarrantyCalculator.dateOnly(DateTime.now());
      final upcomingMaintenance = mntRes
          .getOrElse(() => const [])
          .where((m) {
            final next = m.nextMaintenanceDate;
            if (next == null) return false;
            return !WarrantyCalculator.dateOnly(next).isBefore(today);
          })
          .take(3)
          .map(
            (m) => <String, dynamic>{
              'id': m.id,
              'assetName': summary.assetsById[m.assetId]?.name ?? '',
              'title': m.title,
              'date': m.nextMaintenanceDate!.toIso8601String(),
            },
          )
          .toList();

      final expiringWarranties = summary.expiringWarrantyItems
          .take(3)
          .map(
            (w) => <String, dynamic>{
              'id': w.id,
              'assetName': summary.assetsById[w.assetId]?.name ?? '',
              'endDate': w.endDate.toIso8601String(),
              'remainingDays': w.remainingDays,
            },
          )
          .toList();

      final importantReminders = summary.upcomingReminders
          .take(3)
          .map(
            (r) => <String, dynamic>{
              'id': r.id,
              'title': r.title,
              'scheduledDate': r.scheduledDate.toIso8601String(),
            },
          )
          .toList();

      final payload = <String, dynamic>{
        'updatedAt': DateTime.now().toIso8601String(),
        'upcomingMaintenance': upcomingMaintenance,
        'expiringWarranties': expiringWarranties,
        'importantReminders': importantReminders,
      };

      final rootDir = await _fileStorageService.getRootMediaDir();
      final snapshotFile = File(
        '${rootDir.path}${Platform.pathSeparator}home_widget_snapshot.json',
      );
      await snapshotFile.writeAsString(jsonEncode(payload), flush: true);
    } catch (e) {
      debugPrint('HomeWidgetSyncService.syncSnapshot skipped: $e');
    }
  }
}
