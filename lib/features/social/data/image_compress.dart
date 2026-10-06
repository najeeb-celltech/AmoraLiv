import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Target max bytes for feed uploads (~80 KB keeps storage cheap).
const int _kTargetBytes = 90 * 1024;

/// Compress a photo to a small WebP for feed / avatar uploads.
///
/// Tries progressively stronger settings until under [_kTargetBytes],
/// or returns the smallest attempt.
Future<String> compressPostImage(String sourcePath) async {
  final attempts = <({int quality, int size})>[
    (quality: 62, size: 1080),
    (quality: 48, size: 960),
    (quality: 38, size: 800),
    (quality: 32, size: 720),
    (quality: 28, size: 640),
  ];

  String? bestPath;
  int bestBytes = 1 << 30;

  for (final a in attempts) {
    final outPath =
        '${Directory.systemTemp.path}/amoraliv_${DateTime.now().microsecondsSinceEpoch}_${a.size}.webp';
    try {
      final result = await FlutterImageCompress.compressAndGetFile(
        sourcePath,
        outPath,
        quality: a.quality,
        minWidth: a.size,
        minHeight: a.size,
        format: CompressFormat.webp,
        keepExif: false,
      );
      if (result == null) continue;
      final len = await File(result.path).length();
      if (len > 0 && len < bestBytes) {
        if (bestPath != null && bestPath != result.path) {
          try {
            await File(bestPath).delete();
          } catch (_) {}
        }
        bestPath = result.path;
        bestBytes = len;
      } else {
        try {
          await File(result.path).delete();
        } catch (_) {}
      }
      if (bestBytes <= _kTargetBytes) break;
    } catch (_) {
      // try next tier
    }
  }

  if (bestPath != null) return bestPath;

  // Last resort: JPEG if WebP encoder unavailable on this device.
  final jpgPath =
      '${Directory.systemTemp.path}/amoraliv_${DateTime.now().microsecondsSinceEpoch}.jpg';
  try {
    final jpg = await FlutterImageCompress.compressAndGetFile(
      sourcePath,
      jpgPath,
      quality: 40,
      minWidth: 720,
      minHeight: 720,
      format: CompressFormat.jpeg,
      keepExif: false,
    );
    if (jpg != null) return jpg.path;
  } catch (_) {}

  return sourcePath;
}

/// Copy a picker [XFile]-style path into a stable temp file the compressor
/// and Appwrite upload can always read (fixes gallery content-URI / HEIC cases).
Future<String> materializePickedImage({
  required List<int> bytes,
  String? originalName,
}) async {
  final lower = (originalName ?? '').toLowerCase();
  String ext = '.jpg';
  if (lower.endsWith('.png')) {
    ext = '.png';
  } else if (lower.endsWith('.webp')) {
    ext = '.webp';
  } else if (lower.endsWith('.heic') || lower.endsWith('.heif')) {
    // Write as .heic; compressor will convert, or we fall through to jpeg path.
    ext = '.heic';
  } else if (bytes.length >= 3 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
    ext = '.jpg';
  } else if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    ext = '.png';
  }

  final path =
      '${Directory.systemTemp.path}/amoraliv_pick_${DateTime.now().microsecondsSinceEpoch}$ext';
  await File(path).writeAsBytes(bytes, flush: true);
  return path;
}
