import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import 'image_compress.dart';

/// Pick → materialize → crop (themed) → compress for reliable Android/iOS uploads.
class ImagePickFlow {
  ImagePickFlow._();

  /// Indian ID card aspect ≈ 85.6×54 mm ≈ 1.586∶1.
  static const idCardAspectRatio = CropAspectRatio(ratioX: 1.586, ratioY: 1);

  static Future<String?> pickCropAndCompress({
    required ImageSource source,
    required bool isDark,
    CropStyle cropStyle = CropStyle.rectangle,
    bool lockSquare = true,
    CropAspectRatio? aspectRatio,
    String cropTitle = 'Crop photo',
  }) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      // Avoid aggressive pre-decode failures on large/HEIC gallery files.
      requestFullMetadata: false,
    );
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      throw StateError('empty_image');
    }

    var localPath = await materializePickedImage(
      bytes: bytes,
      originalName: picked.name,
    );

    // Normalize HEIC / PNG / WebP → JPEG so the cropper always accepts it.
    localPath = await _normalizeToJpeg(localPath);

    final cropped = await _crop(
      sourcePath: localPath,
      isDark: isDark,
      cropStyle: cropStyle,
      lockSquare: lockSquare,
      aspectRatio: aspectRatio,
      title: cropTitle,
    );
    if (cropped == null) return null;

    return compressPostImage(cropped);
  }

  static Future<String> _normalizeToJpeg(String path) async {
    final lower = path.toLowerCase();
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return path;

    final out =
        '${Directory.systemTemp.path}/amoraliv_norm_${DateTime.now().microsecondsSinceEpoch}.jpg';
    try {
      final result = await FlutterImageCompress.compressAndGetFile(
        path,
        out,
        quality: 90,
        minWidth: 2048,
        minHeight: 2048,
        format: CompressFormat.jpeg,
        keepExif: false,
      );
      if (result != null && await File(result.path).exists()) {
        return result.path;
      }
    } catch (_) {}
    return path;
  }

  static Future<String?> _crop({
    required String sourcePath,
    required bool isDark,
    required CropStyle cropStyle,
    required bool lockSquare,
    CropAspectRatio? aspectRatio,
    required String title,
  }) async {
    const toolbar = AppColors.brandIndigo;
    final bg = isDark ? AppColors.darkScaffold : Colors.white;
    const accent = AppColors.brandCyan;
    final ratio = aspectRatio ??
        (lockSquare ? CropAspectRatio(ratioX: 1, ratioY: 1) : null);
    final lockRatio = lockSquare || aspectRatio != null;

    final file = await ImageCropper().cropImage(
      sourcePath: sourcePath,
      maxWidth: 1600,
      maxHeight: 1600,
      compressFormat: ImageCompressFormat.jpg,
      compressQuality: 88,
      aspectRatio: ratio,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: title,
          toolbarColor: toolbar,
          toolbarWidgetColor: Colors.white,
          statusBarLight: false,
          navBarLight: !isDark,
          backgroundColor: bg,
          activeControlsWidgetColor: accent,
          dimmedLayerColor: Colors.black.withValues(alpha: 0.55),
          cropFrameColor: accent,
          cropGridColor: accent.withValues(alpha: 0.45),
          cropStyle: cropStyle,
          initAspectRatio: CropAspectRatioPreset.square,
          lockAspectRatio: lockRatio,
          hideBottomControls: false,
          aspectRatioPresets: lockSquare
              ? [CropAspectRatioPreset.square]
              : [
                  CropAspectRatioPreset.original,
                  CropAspectRatioPreset.square,
                  CropAspectRatioPreset.ratio4x3,
                  CropAspectRatioPreset.ratio16x9,
                ],
        ),
        IOSUiSettings(
          title: title,
          aspectRatioLockEnabled: lockRatio,
          resetAspectRatioEnabled: !lockRatio,
          aspectRatioPickerButtonHidden: lockRatio,
          cropStyle: cropStyle,
          aspectRatioPresets: lockSquare
              ? [CropAspectRatioPreset.square]
              : [
                  CropAspectRatioPreset.original,
                  CropAspectRatioPreset.square,
                  CropAspectRatioPreset.ratio4x3,
                  CropAspectRatioPreset.ratio16x9,
                ],
        ),
      ],
    );
    return file?.path;
  }
}
