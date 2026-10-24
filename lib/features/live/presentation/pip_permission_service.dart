import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'live_mini_player_service.dart';

/// Service for managing device Picture-in-Picture (PiP) permissions and settings.
class PipPermissionService {
  PipPermissionService._();

  static const String pipPrefKey = 'pip_mode_enabled';
  static const MethodChannel _channel = MethodChannel('com.amoraliv.app/pip');

  /// Notifies whether Android native activity is currently in Picture-in-Picture mode.
  static final ValueNotifier<bool> isInNativePipMode = ValueNotifier<bool>(false);

  static bool _initialized = false;

  /// Initializes listening to native Android PiP mode change callbacks.
  static void initialize() {
    if (_initialized) return;
    _initialized = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onPipModeChanged') {
        final inPip = call.arguments as bool? ?? false;
        isInNativePipMode.value = inPip;
      }
    });
  }

  /// Checks whether Picture-in-Picture mode is enabled in the app settings.
  static Future<bool> isPipModeEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(pipPrefKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  static bool get _isAndroidOrTest =>
      Platform.isAndroid || Platform.environment.containsKey('FLUTTER_TEST');

  /// Informs Android native layer whether a live stream is currently active and PiP is enabled,
  /// enabling seamless transition to floating background mini player on app exit/home gesture.
  static Future<void> updateNativePipState() async {
    if (!_isAndroidOrTest) return;
    try {
      final bool isLiveActive = LiveMiniPlayerService.instance.hasActiveLiveStream;
      final bool isEnabled = isLiveActive && await isPipModeEnabled();
      final bool hasPermission = !Platform.isAndroid || await isPipPermissionGranted();
      await _channel.invokeMethod('updatePipState', {'enabled': isEnabled && hasPermission});
    } catch (e) {
      debugPrint('PipPermissionService updateNativePipState error: $e');
    }
  }

  /// Manually requests Android to enter native Picture-in-Picture mode.
  static Future<bool> enterNativePip() async {
    if (!_isAndroidOrTest) return false;
    try {
      final res = await _channel.invokeMethod<bool>('enterPip');
      return res ?? false;
    } catch (e) {
      debugPrint('PipPermissionService enterNativePip error: $e');
      return false;
    }
  }

  /// Checks if the device supports Picture-in-Picture.
  static Future<bool> isPipSupported() async {
    if (!_isAndroidOrTest) {
      return true;
    }
    try {
      final supported = await _channel.invokeMethod<bool>('isPipSupported');
      return supported ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Checks whether Picture-in-Picture permission is granted for the app.
  static Future<bool> isPipPermissionGranted() async {
    if (!_isAndroidOrTest) {
      return true;
    }
    try {
      final granted = await _channel.invokeMethod<bool>('isPipPermissionGranted');
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens the phone's Picture-in-Picture permission screen directly for AmoraLiv.
  static Future<void> openPipSettings() async {
    if (Platform.isAndroid) {
      try {
        final success = await _channel.invokeMethod<bool>('openPipSettings');
        if (success == true) return;
      } catch (e) {
        debugPrint('PipPermissionService openPipSettings error: $e');
      }
    }
    // Fallback across platforms
    try {
      await openAppSettings();
    } catch (e) {
      debugPrint('PipPermissionService openAppSettings fallback error: $e');
    }
  }

  /// Prompts the user with a permission dialog for Picture-in-Picture.
  /// If the user confirms, takes them directly to the phone's PiP settings.
  static Future<void> showPipPermissionDialog(BuildContext context) async {
    bool isGranted = false;
    try {
      isGranted = await isPipPermissionGranted();
    } catch (_) {}

    if (!context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1B1928),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.12),
            width: 1,
          ),
        ),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        title: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFFF2D55).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.picture_in_picture_alt_rounded,
                color: Color(0xFFFF2D55),
                size: 28,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Picture-in-Picture',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isGranted
                  ? 'Picture-in-Picture is currently allowed on your phone. You can manage or disable this anytime in your phone settings.'
                  : 'Allow AmoraLiv to use Picture-in-Picture mode on your phone? This lets live streams keep playing in a floating window while using other apps.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.82),
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isGranted ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                    size: 15,
                    color: isGranted ? const Color(0xFF34C759) : const Color(0xFFFF9500),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isGranted ? 'Permission currently active' : 'Special App Access required',
                    style: TextStyle(
                      color: isGranted ? const Color(0xFF34C759) : const Color(0xFFFF9500),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFF2D55),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text(
                    'Open Settings',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await openPipSettings();
    }
  }
}
