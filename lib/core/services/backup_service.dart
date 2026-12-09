import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:dartz/dartz.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../features/assets/data/models/asset_model.dart';
import '../../features/assets/data/models/category_model.dart';
import '../../features/documents/data/models/document_model.dart';
import '../../features/maintenance/data/models/maintenance_model.dart';
import '../../features/reminders/data/models/reminder_model.dart';
import '../../features/settings/data/models/app_settings_model.dart';
import '../../features/warranties/data/models/warranty_model.dart';
import '../database/database_service.dart';
import '../utils/constants/app_constants.dart';
import '../utils/constants/hive_constants.dart';
import '../utils/helpers/failure.dart';
import 'app_services.dart';
import 'file_storage_service.dart';

class BackupManifest {
  const BackupManifest({
    required this.formatVersion,
    required this.appVersion,
    required this.createdAt,
    required this.dataSha256,
    required this.counts,
  });

  final int formatVersion;
  final String appVersion;
  final DateTime createdAt;
  final String dataSha256;
  final Map<String, int> counts;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'formatVersion': formatVersion,
        'appVersion': appVersion,
        'createdAt': createdAt.toIso8601String(),
        'dataSha256': dataSha256,
        'counts': counts,
      };

  factory BackupManifest.fromJson(Map<String, dynamic> json) {
    final countsRaw = json['counts'] as Map<String, dynamic>? ?? const {};
    return BackupManifest(
      formatVersion: (json['formatVersion'] as num).toInt(),
      appVersion: json['appVersion'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      dataSha256: json['dataSha256'] as String,
      counts: countsRaw.map(
        (key, value) => MapEntry<String, int>(key, (value as num).toInt()),
      ),
    );
  }
}

/// Handles portable ZIP backup creation and validated atomic restoration.
class BackupService {
  BackupService({
    required this._databaseService,
    required this._fileStorageService,
    required this._appServices,
  });

  final DatabaseService _databaseService;
  final FileStorageService _fileStorageService;
  final AppServices _appServices;

  /// Builds a portable ZIP archive containing all Hive data + referenced media.
  Future<Either<Failure, Uint8List>> createBackupBytes() async {
    try {
      final archive = Archive();
      final mediaFilesToInclude = <String, File>{};

      // Export assets with portable relative paths
      final assetsJson = _databaseService.assetsBox.values.map((asset) {
        final map = asset.toJson();
        if (asset.imagePath != null && asset.imagePath!.isNotEmpty) {
          final file = File(asset.imagePath!);
          if (file.existsSync()) {
            final fileName = _basename(asset.imagePath!);
            final relPath = 'media/images/$fileName';
            mediaFilesToInclude[relPath] = file;
            map['imagePath'] = relPath;
          } else {
            map['imagePath'] = null;
          }
        }
        map['thumbnailPath'] = null;
        return map;
      }).toList();

      final categoriesJson =
          _databaseService.categoriesBox.values.map((c) => c.toJson()).toList();
      final warrantiesJson =
          _databaseService.warrantiesBox.values.map((w) => w.toJson()).toList();
      final maintenanceJson =
          _databaseService.maintenanceBox.values.map((m) => m.toJson()).toList();
      final remindersJson =
          _databaseService.remindersBox.values.map((r) => r.toJson()).toList();

      final documentsJson = _databaseService.documentsBox.values.map((doc) {
        final map = doc.toJson();
        final file = File(doc.filePath);
        if (file.existsSync()) {
          final fileName = _basename(doc.filePath);
          final relPath = 'media/documents/$fileName';
          mediaFilesToInclude[relPath] = file;
          map['filePath'] = relPath;
        }
        return map;
      }).toList();

      final settingsModel = _databaseService.settingsBox
          .get(HiveConstants.settingsRecordKey);

      final dataMap = <String, dynamic>{
        'assets': assetsJson,
        'categories': categoriesJson,
        'warranties': warrantiesJson,
        'maintenance': maintenanceJson,
        'reminders': remindersJson,
        'documents': documentsJson,
        'settings': settingsModel?.toJson(),
      };

      final dataBytes = utf8.encode(jsonEncode(dataMap));
      final dataDigest = sha256.convert(dataBytes).toString();

      final appVersion = await _getAppVersion();
      final manifest = BackupManifest(
        formatVersion: AppConstants.backupFormatVersion,
        appVersion: appVersion,
        createdAt: DateTime.now().toUtc(),
        dataSha256: dataDigest,
        counts: <String, int>{
          'assets': assetsJson.length,
          'categories': categoriesJson.length,
          'warranties': warrantiesJson.length,
          'maintenance': maintenanceJson.length,
          'reminders': remindersJson.length,
          'documents': documentsJson.length,
        },
      );
      final manifestBytes = utf8.encode(jsonEncode(manifest.toJson()));

      archive.addFile(
        ArchiveFile.bytes('manifest.json', manifestBytes),
      );
      archive.addFile(
        ArchiveFile.bytes('data.json', dataBytes),
      );

      for (final entry in mediaFilesToInclude.entries) {
        final bytes = await entry.value.readAsBytes();
        archive.addFile(ArchiveFile.bytes(entry.key, bytes));
      }

      final zipBytes = ZipEncoder().encodeBytes(archive);
      return Right<Failure, Uint8List>(zipBytes);
    } catch (e) {
      return Left<Failure, Uint8List>(
        BackupFailure('Failed to create backup: $e'),
      );
    }
  }

  /// Validates [archiveFilePath] completely inside a temporary staging
  /// directory before applying an atomic snapshot-protected restore.
  Future<Either<Failure, void>> restoreFromFile(String archiveFilePath) async {
    Directory? stagingDir;
    try {
      final sourceFile = File(archiveFilePath);
      if (!await sourceFile.exists()) {
        return const Left<Failure, void>(
          BackupFailure('backup.invalid_archive'),
        );
      }

      final rawBytes = await sourceFile.readAsBytes();
      final Archive archive;
      try {
        archive = ZipDecoder().decodeBytes(rawBytes);
      } catch (_) {
        return const Left<Failure, void>(
          BackupFailure('backup.invalid_archive'),
        );
      }

      stagingDir = await Directory.systemTemp.createTemp('hafez_restore_');
      final stagingCanonical = await stagingDir.resolveSymbolicLinks();

      // 1. Safe extraction with strict path traversal checks
      for (final file in archive) {
        if (!file.isFile) continue;
        final entryName = file.name.replaceAll('\\', '/');
        if (!_isSafeArchivePath(entryName)) {
          return const Left<Failure, void>(
            BackupFailure('backup.invalid_archive'),
          );
        }
        final outFile = File(
          '${stagingDir.path}${Platform.pathSeparator}${entryName.replaceAll('/', Platform.pathSeparator)}',
        );
        await outFile.parent.create(recursive: true);
        final resolvedParent = await outFile.parent.resolveSymbolicLinks();
        if (!resolvedParent.startsWith(stagingCanonical)) {
          return const Left<Failure, void>(
            BackupFailure('backup.invalid_archive'),
          );
        }
        await outFile.writeAsBytes(file.content as List<int>, flush: true);
      }

      // 2. Validate manifest.json & data.json integrity
      final manifestFile =
          File('${stagingDir.path}${Platform.pathSeparator}manifest.json');
      final dataFile =
          File('${stagingDir.path}${Platform.pathSeparator}data.json');
      if (!await manifestFile.exists() || !await dataFile.exists()) {
        return const Left<Failure, void>(
          BackupFailure('backup.invalid_archive'),
        );
      }

      final BackupManifest manifest;
      try {
        final decodedManifest =
            jsonDecode(await manifestFile.readAsString()) as Map<String, dynamic>;
        manifest = BackupManifest.fromJson(decodedManifest);
      } catch (_) {
        return const Left<Failure, void>(
          BackupFailure('backup.invalid_archive'),
        );
      }

      if (manifest.formatVersion < 1 ||
          manifest.formatVersion > AppConstants.backupFormatVersion) {
        return const Left<Failure, void>(
          BackupFailure('backup.version_mismatch'),
        );
      }

      final dataBytes = await dataFile.readAsBytes();
      final actualSha256 = sha256.convert(dataBytes).toString();
      if (actualSha256 != manifest.dataSha256) {
        return const Left<Failure, void>(
          BackupFailure('backup.invalid_archive'),
        );
      }

      // 3. Parse and validate all records before touching Hive
      final Map<String, dynamic> dataMap;
      final List<CategoryModel> parsedCategories;
      final List<AssetModel> parsedAssets;
      final List<WarrantyModel> parsedWarranties;
      final List<MaintenanceModel> parsedMaintenance;
      final List<ReminderModel> parsedReminders;
      final List<DocumentModel> parsedDocuments;
      final AppSettingsModel? parsedSettings;

      try {
        dataMap = jsonDecode(utf8.decode(dataBytes)) as Map<String, dynamic>;
        parsedCategories = (dataMap['categories'] as List<dynamic>)
            .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
            .toList();
        parsedAssets = (dataMap['assets'] as List<dynamic>)
            .map((e) => AssetModel.fromJson(e as Map<String, dynamic>))
            .toList();
        parsedWarranties = (dataMap['warranties'] as List<dynamic>)
            .map((e) => WarrantyModel.fromJson(e as Map<String, dynamic>))
            .toList();
        parsedMaintenance = (dataMap['maintenance'] as List<dynamic>)
            .map((e) => MaintenanceModel.fromJson(e as Map<String, dynamic>))
            .toList();
        parsedReminders = (dataMap['reminders'] as List<dynamic>)
            .map((e) => ReminderModel.fromJson(e as Map<String, dynamic>))
            .toList();
        parsedDocuments = (dataMap['documents'] as List<dynamic>)
            .map((e) => DocumentModel.fromJson(e as Map<String, dynamic>))
            .toList();
        parsedSettings = dataMap['settings'] != null
            ? AppSettingsModel.fromJson(
                dataMap['settings'] as Map<String, dynamic>,
              )
            : null;
      } catch (_) {
        return const Left<Failure, void>(
          BackupFailure('backup.invalid_archive'),
        );
      }

      // 4. Snapshot existing Hive state for atomic rollback on failure
      final prevAssets = Map<dynamic, AssetModel>.from(
        _databaseService.assetsBox.toMap(),
      );
      final prevCategories = Map<dynamic, CategoryModel>.from(
        _databaseService.categoriesBox.toMap(),
      );
      final prevWarranties = Map<dynamic, WarrantyModel>.from(
        _databaseService.warrantiesBox.toMap(),
      );
      final prevMaintenance = Map<dynamic, MaintenanceModel>.from(
        _databaseService.maintenanceBox.toMap(),
      );
      final prevReminders = Map<dynamic, ReminderModel>.from(
        _databaseService.remindersBox.toMap(),
      );
      final prevDocuments = Map<dynamic, DocumentModel>.from(
        _databaseService.documentsBox.toMap(),
      );
      final prevSettings = _databaseService.settingsBox
          .get(HiveConstants.settingsRecordKey);

      try {
        // Relocate media files into app-managed directories
        final imagesDir = await _fileStorageService.getImagesDir();
        final docsDir = await _fileStorageService.getDocumentsDir();

        final restoredAssets = <AssetModel>[];
        for (final asset in parsedAssets) {
          String? restoredImagePath;
          if (asset.imagePath != null && asset.imagePath!.isNotEmpty) {
            final stagedImage = _resolveStagedMedia(stagingDir, asset.imagePath!);
            if (stagedImage != null && await stagedImage.exists()) {
              final target =
                  '${imagesDir.path}${Platform.pathSeparator}${_basename(stagedImage.path)}';
              await stagedImage.copy(target);
              restoredImagePath = target;
            }
          }
          restoredAssets.add(
            AssetModel(
              id: asset.id,
              name: asset.name,
              categoryId: asset.categoryId,
              brand: asset.brand,
              model: asset.model,
              serialNumber: asset.serialNumber,
              purchasePrice: asset.purchasePrice,
              purchaseDate: asset.purchaseDate,
              condition: asset.condition,
              notes: asset.notes,
              imagePath: restoredImagePath,
              thumbnailPath: null,
              createdAt: asset.createdAt,
              updatedAt: asset.updatedAt,
            ),
          );
        }

        final restoredDocuments = <DocumentModel>[];
        for (final doc in parsedDocuments) {
          var restoredDocPath = doc.filePath;
          final stagedDoc = _resolveStagedMedia(stagingDir, doc.filePath);
          if (stagedDoc != null && await stagedDoc.exists()) {
            final target =
                '${docsDir.path}${Platform.pathSeparator}${_basename(stagedDoc.path)}';
            await stagedDoc.copy(target);
            restoredDocPath = target;
          }
          restoredDocuments.add(
            DocumentModel(
              id: doc.id,
              assetId: doc.assetId,
              warrantyId: doc.warrantyId,
              name: doc.name,
              type: doc.type,
              filePath: restoredDocPath,
              fileExtension: doc.fileExtension,
              addedAt: doc.addedAt,
              notes: doc.notes,
            ),
          );
        }

        // Write restored records atomically into Hive
        await _databaseService.categoriesBox.clear();
        for (final c in parsedCategories) {
          await _databaseService.categoriesBox.put(c.id, c);
        }
        await _databaseService.assetsBox.clear();
        for (final a in restoredAssets) {
          await _databaseService.assetsBox.put(a.id, a);
        }
        await _databaseService.warrantiesBox.clear();
        for (final w in parsedWarranties) {
          await _databaseService.warrantiesBox.put(w.id, w);
        }
        await _databaseService.maintenanceBox.clear();
        for (final m in parsedMaintenance) {
          await _databaseService.maintenanceBox.put(m.id, m);
        }
        await _databaseService.remindersBox.clear();
        for (final r in parsedReminders) {
          await _databaseService.remindersBox.put(r.id, r);
        }
        await _databaseService.documentsBox.clear();
        for (final d in restoredDocuments) {
          await _databaseService.documentsBox.put(d.id, d);
        }
        if (parsedSettings != null) {
          await _databaseService.settingsBox
              .put(HiveConstants.settingsRecordKey, parsedSettings);
        }

        await _appServices.reconcileNotifications();
        return const Right<Failure, void>(null);
      } catch (e) {
        // Roll back Hive boxes if anything failed mid-restore
        await _databaseService.categoriesBox.clear();
        await _databaseService.categoriesBox.putAll(prevCategories);
        await _databaseService.assetsBox.clear();
        await _databaseService.assetsBox.putAll(prevAssets);
        await _databaseService.warrantiesBox.clear();
        await _databaseService.warrantiesBox.putAll(prevWarranties);
        await _databaseService.maintenanceBox.clear();
        await _databaseService.maintenanceBox.putAll(prevMaintenance);
        await _databaseService.remindersBox.clear();
        await _databaseService.remindersBox.putAll(prevReminders);
        await _databaseService.documentsBox.clear();
        await _databaseService.documentsBox.putAll(prevDocuments);
        if (prevSettings != null) {
          await _databaseService.settingsBox
              .put(HiveConstants.settingsRecordKey, prevSettings);
        }
        return Left<Failure, void>(BackupFailure('Restore rolled back: $e'));
      }
    } catch (e) {
      return Left<Failure, void>(BackupFailure('Restore failed: $e'));
    } finally {
      if (stagingDir != null && await stagingDir.exists()) {
        await stagingDir.delete(recursive: true);
      }
    }
  }

  File? _resolveStagedMedia(Directory stagingDir, String archiveRelPath) {
    final normalized = archiveRelPath.replaceAll('\\', '/');
    if (!_isSafeArchivePath(normalized)) return null;
    return File(
      '${stagingDir.path}${Platform.pathSeparator}${normalized.replaceAll('/', Platform.pathSeparator)}',
    );
  }

  bool _isSafeArchivePath(String entryName) {
    if (entryName.isEmpty) return false;
    if (entryName.contains('\x00')) return false;
    if (entryName.startsWith('/') || entryName.startsWith('\\')) return false;
    if (entryName.contains(':')) return false;
    final segments = entryName.split('/');
    if (segments.any((s) => s == '..' || s == '.' || s.isEmpty)) return false;
    return true;
  }

  String _basename(String path) =>
      path.replaceAll('\\', '/').split('/').last;

  Future<String> _getAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return '${info.version}+${info.buildNumber}';
    } catch (_) {
      return '1.0.0+1';
    }
  }
}
