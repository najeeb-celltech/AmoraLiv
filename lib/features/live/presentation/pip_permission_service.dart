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

  /// Checks whether Picture-in-Picture mode is enabled in the app settings and granted on phone.
  static Future<bool> isPipModeEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userPref = prefs.getBool(pipPrefKey) ?? false;
      if (!userPref) return false;
      return await isPipPermissionGranted();
    } catch (_) {
      return false;
    }
  }

  static bool get _isAndroidOrTest =>
      Platform.isAndroid || Platform.environment.containsKey('FLUTTER_TEST');

  static int _pipSyncEpoch = 0;

  /// Informs Android native layer whether a live stream is currently active and PiP is enabled,
  /// enabling seamless transition to floating background mini player on app exit/home gesture.
  static Future<void> updateNativePipState() async {
    if (!_isAndroidOrTest) return;
    final int syncEpoch = ++_pipSyncEpoch;
    try {
      final bool isLiveEligible = LiveMiniPlayerService.instance.isNativePipEligible;
      if (!isLiveEligible) {
        if (syncEpoch != _pipSyncEpoch) return;
        await _channel.invokeMethod('updatePipState', {'enabled': false});
        return;
      }
      final bool isEnabled = await isPipModeEnabled();
      if (syncEpoch != _pipSyncEpoch) return;
      final bool hasPermission = !Platform.isAndroid || await isPipPermissionGranted();
      if (syncEpoch != _pipSyncEpoch) return;
      final bool stillEligible = LiveMiniPlayerService.instance.isNativePipEligible;
      await _channel.invokeMethod(
        'updatePipState',
        {'enabled': stillEligible && isEnabled && hasPermission},
      );
    } on MissingPluginException {
      // Ignore in widget tests that do not register the native PiP channel mock.
    } catch (e) {
      debugPrint('PipPermissionService updateNativePipState error: $e');
    }
  }

  /// Manually requests Android to enter native Picture-in-Picture mode.
  static Future<bool> enterNativePip() async {
    if (!_isAndroidOrTest) return false;
    if (!LiveMiniPlayerService.instance.isNativePipEligible) return false;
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
    if (_isAndroidOrTest) {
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
  /// If the user confirms, opens the phone's Picture-in-Picture settings so the phone
  /// asks permission to turn on the PiP feature.
  static Future<bool> showPipPermissionDialog(BuildContext context) async {
    if (!context.mounted) return false;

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
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Allow AmoraLiv to use Picture-in-Picture mode on your phone? This lets live streams keep playing in a floating window while using other apps.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFFD1D5DB),
                fontSize: 13.5,
                height: 1.45,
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
                    'Allow',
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
      return true;
    }
    return false;
  }
}
