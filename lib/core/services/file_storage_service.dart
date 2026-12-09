import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Storage usage summary for locally persisted images and documents.
class LocalStorageStats {
  const LocalStorageStats({
    required this.fileCount,
    required this.totalBytes,
  });

  final int fileCount;
  final int totalBytes;

  String get formattedSize {
    if (totalBytes < 1024) return '$totalBytes B';
    if (totalBytes < 1024 * 1024) {
      return '${(totalBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(totalBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
}

/// Manages local application directories for images and documents.
class FileStorageService {
  FileStorageService({Uuid? uuid, this._rootOverride})
      : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;
  final String? _rootOverride;

  Future<Directory> getRootMediaDir() async {
    if (_rootOverride != null) {
      final dir = Directory('$_rootOverride${Platform.pathSeparator}hafez_media');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    }
    final appDir = await getApplicationDocumentsDirectory();
    final mediaDir =
        Directory('${appDir.path}${Platform.pathSeparator}hafez_media');
    if (!await mediaDir.exists()) {
      await mediaDir.create(recursive: true);
    }
    return mediaDir;
  }

  Future<Directory> getImagesDir() async {
    final root = await getRootMediaDir();
    final dir = Directory('${root.path}${Platform.pathSeparator}images');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> getDocumentsDir() async {
    final root = await getRootMediaDir();
    final dir = Directory('${root.path}${Platform.pathSeparator}documents');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Copies [sourcePath] into the managed images directory with a unique name.
  Future<String> saveAssetImage(String sourcePath) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw FileSystemException('Source image not found', sourcePath);
    }
    final imagesDir = await getImagesDir();
    final ext = _extractExtension(sourcePath, fallback: 'jpg');
    final fileName = 'img_${_uuid.v4()}.$ext';
    final destPath = '${imagesDir.path}${Platform.pathSeparator}$fileName';
    await sourceFile.copy(destPath);
    return destPath;
  }

  /// Copies [sourcePath] into the managed documents directory with a unique name.
  Future<String> saveDocumentFile(String sourcePath) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw FileSystemException('Source document not found', sourcePath);
    }
    final docsDir = await getDocumentsDir();
    final ext = _extractExtension(sourcePath, fallback: 'pdf');
    final fileName = 'doc_${_uuid.v4()}.$ext';
    final destPath = '${docsDir.path}${Platform.pathSeparator}$fileName';
    await sourceFile.copy(destPath);
    return destPath;
  }

  Future<void> deleteFileIfExists(String? filePath) async {
    if (filePath == null || filePath.trim().isEmpty) return;
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Failed to delete file $filePath: $e');
    }
  }

  Future<bool> fileExists(String? filePath) async {
    if (filePath == null || filePath.trim().isEmpty) return false;
    try {
      return await File(filePath).exists();
    } catch (_) {
      return false;
    }
  }

  Future<LocalStorageStats> calculateStorageStats() async {
    try {
      final root = await getRootMediaDir();
      if (!await root.exists()) {
        return const LocalStorageStats(fileCount: 0, totalBytes: 0);
      }
      var count = 0;
      var bytes = 0;
      await for (final entity in root.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          count++;
          bytes += await entity.length();
        }
      }
      return LocalStorageStats(fileCount: count, totalBytes: bytes);
    } catch (_) {
      return const LocalStorageStats(fileCount: 0, totalBytes: 0);
    }
  }

  Future<void> clearAllMedia() async {
    try {
      final root = await getRootMediaDir();
      if (await root.exists()) {
        await root.delete(recursive: true);
      }
    } catch (e) {
      debugPrint('Failed to clear media directory: $e');
    }
  }

  String extractExtension(String path) => _extractExtension(path, fallback: '');

  String _extractExtension(String path, {required String fallback}) {
    final normalized = path.replaceAll('\\', '/');
    final lastSegment = normalized.split('/').last;
    final dotIndex = lastSegment.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == lastSegment.length - 1) {
      return fallback;
    }
    return lastSegment.substring(dotIndex + 1).toLowerCase();
  }
}
