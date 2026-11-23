import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/di/injector.dart';
import 'profile_repository.dart';

/// Result returned after clearing the application's cache.
class AppCacheClearResult {
  final int previousBytes;
  final int remainingBytes;

  const AppCacheClearResult({
    required this.previousBytes,
    required this.remainingBytes,
  });

  int get freedBytes =>
      previousBytes > remainingBytes ? previousBytes - remainingBytes : 0;
}

/// Manages measuring and deleting the app's temporary/disk and in-memory caches
/// without touching persistent user data, preferences, or saved profile photos.
class AppCacheService {
  AppCacheService._();

  /// Test hook to override resolved cache directories in unit/widget tests.
  @visibleForTesting
  static Future<List<Directory>> Function()? cacheDirectoriesOverride;

  /// Resolves all unique, top-level cache directories owned by the app.
  static Future<List<Directory>> _resolveCacheDirectories() async {
    if (cacheDirectoriesOverride != null) {
      return _deduplicateDirectories(await cacheDirectoriesOverride!());
    }

    final dirs = <Directory>[];

    try {
      dirs.add(await getTemporaryDirectory());
    } catch (_) {}

    try {
      dirs.add(await getApplicationCacheDirectory());
    } catch (_) {}

    try {
      if (Platform.isAndroid) {
        final extCaches = await getExternalCacheDirectories();
        if (extCaches != null) {
          dirs.addAll(extCaches);
        }
      }
    } catch (_) {}

    return _deduplicateDirectories(dirs);
  }

  static List<Directory> _deduplicateDirectories(List<Directory> dirs) {
    final byCanonical = <String, Directory>{};
    for (final dir in dirs) {
      final canonical = _canonicalPath(dir.path);
      if (canonical.isNotEmpty) {
        byCanonical.putIfAbsent(canonical, () => dir);
      }
    }

    // Drop directories that are already nested inside another resolved cache dir.
    final sortedKeys = byCanonical.keys.toList()
      ..sort((a, b) => a.length.compareTo(b.length));
    final keptKeys = <String>[];
    final sep = Platform.pathSeparator;
    for (final key in sortedKeys) {
      final isNested = keptKeys.any(
        (parent) => key == parent || key.startsWith('$parent$sep'),
      );
      if (!isNested) {
        keptKeys.add(key);
      }
    }

    return [for (final k in keptKeys) byCanonical[k]!];
  }

  static String _canonicalPath(String rawPath) {
    final trimmed = rawPath.trim();
    if (trimmed.isEmpty) return '';
    try {
      final entityType = FileSystemEntity.typeSync(trimmed);
      if (entityType == FileSystemEntityType.directory) {
        return Directory(trimmed).resolveSymbolicLinksSync();
      }
      if (entityType == FileSystemEntityType.file) {
        return File(trimmed).resolveSymbolicLinksSync();
      }
    } catch (_) {}
    return trimmed;
  }

  /// Preserves the user's active local profile avatar file if it happens to
  /// reside inside a cache directory (e.g. offline image cropper output).
  static Set<String> _collectPreservedFilePaths() {
    final preserved = <String>{};
    try {
      if (sl.isRegistered<ProfileRepository>()) {
        final avatar =
            (sl<ProfileRepository>().peekMine()?.data['avatarFileId']
                    as String?)
                ?.trim() ??
            '';
        if (avatar.isNotEmpty &&
            !avatar.startsWith('http://') &&
            !avatar.startsWith('https://') &&
            !avatar.startsWith('assets/') &&
            avatar != 'koala') {
          final file = File(avatar);
          if (file.existsSync()) {
            final canonical = _canonicalPath(file.path);
            if (canonical.isNotEmpty) {
              preserved.add(canonical);
            }
          }
        }
      }
    } catch (_) {}
    return preserved;
  }

  /// Returns total clearable app cache size in bytes (disk cache + image cache).
  static Future<int> getCacheSizeBytes() async {
    int totalBytes = 0;
    try {
      totalBytes += PaintingBinding.instance.imageCache.currentSizeBytes;
    } catch (_) {}

    final preserved = _collectPreservedFilePaths();
    final dirs = await _resolveCacheDirectories();
    for (final dir in dirs) {
      totalBytes += await _directorySizeBytes(dir, preserved);
    }
    return totalBytes;
  }

  static Future<int> _directorySizeBytes(
    Directory dir,
    Set<String> preservedCanonicalPaths,
  ) async {
    int size = 0;
    try {
      if (!await dir.exists()) return 0;
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          try {
            if (preservedCanonicalPaths.isNotEmpty &&
                preservedCanonicalPaths.contains(_canonicalPath(entity.path))) {
              continue;
            }
            size += await entity.length();
          } catch (_) {}
        }
      }
    } catch (_) {}
    return size;
  }

  /// Deletes all clearable app cache files (disk cache + Flutter image cache)
  /// while keeping root cache directories and persistent user data intact.
  static Future<AppCacheClearResult> clearAppCache() async {
    final previousBytes = await getCacheSizeBytes();

    try {
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
    } catch (_) {}

    final preserved = _collectPreservedFilePaths();
    final dirs = await _resolveCacheDirectories();
    for (final dir in dirs) {
      await _clearDirectoryContents(dir, preserved);
    }

    final remainingBytes = await getCacheSizeBytes();
    return AppCacheClearResult(
      previousBytes: previousBytes,
      remainingBytes: remainingBytes,
    );
  }

  static Future<void> _clearDirectoryContents(
    Directory dir,
    Set<String> preservedCanonicalPaths,
  ) async {
    try {
      if (!await dir.exists()) return;
      final sep = Platform.pathSeparator;
      await for (final entity in dir.list(followLinks: false)) {
        try {
          final canonical = _canonicalPath(entity.path);
          if (entity is File || entity is Link) {
            if (preservedCanonicalPaths.contains(canonical)) continue;
            await entity.delete();
          } else if (entity is Directory) {
            await _clearDirectoryContents(entity, preservedCanonicalPaths);
            final containsPreserved = preservedCanonicalPaths.any(
              (p) => p == canonical || p.startsWith('$canonical$sep'),
            );
            if (!containsPreserved) {
              try {
                await entity.delete();
              } catch (_) {}
            }
          }
        } catch (_) {
          // Skip OS-locked or in-use files and continue clearing the rest.
        }
      }
    } catch (_) {}
  }

  /// Formats a byte count into a clean human-readable label (e.g. `12.45 MB`).
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 MB';
    const kb = 1024;
    const mb = kb * 1024;
    const gb = mb * 1024;
    if (bytes >= gb) {
      return '${(bytes / gb).toStringAsFixed(2)} GB';
    }
    if (bytes >= mb) {
      return '${(bytes / mb).toStringAsFixed(2)} MB';
    }
    if (bytes >= kb) {
      return '${(bytes / kb).toStringAsFixed(1)} KB';
    }
    return '$bytes B';
  }
}
