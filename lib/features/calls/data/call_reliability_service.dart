import 'package:flutter/material.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Prompts for notification / full-screen / battery-unrestricted settings so
/// incoming calls still ring when the app is backgrounded or killed.
class CallReliabilityService {
  CallReliabilityService._();
  static final instance = CallReliabilityService._();

  static const _promptedKey = 'amoraliv_call_reliability_prompted_v2';

  Future<void> ensureBasicPermissions() async {
    try {
      if (!(await Permission.notification.isGranted)) {
        await Permission.notification.request();
      }
    } catch (_) {}

    try {
      final can = await FlutterCallkitIncoming.canUseFullScreenIntent();
      if (can != true) {
        await FlutterCallkitIncoming.requestFullIntentPermission();
      }
    } catch (_) {}
  }

  /// After login / home ready: one-time guidance for OEM battery killers.
  Future<void> maybePrompt(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_promptedKey) == true) {
        // Still quietly request notification if revoked.
        await ensureBasicPermissions();
        return;
      }

      await ensureBasicPermissions();

      var needsBattery = false;
      try {
        needsBattery =
            !(await Permission.ignoreBatteryOptimizations.isGranted);
      } catch (_) {
        needsBattery = true;
      }

      var needsNotif = false;
      try {
        needsNotif = !(await Permission.notification.isGranted);
      } catch (_) {}

      if (!context.mounted) return;
      if (!needsBattery && !needsNotif) {
        await prefs.setBool(_promptedKey, true);
        return;
      }

      final go = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Stay reachable for calls'),
          content: const Text(
            'For reliable incoming calls when AmoraLiv is closed, please:\n\n'
            '• Allow notifications\n'
            '• Turn off battery optimization for AmoraLiv\n'
            '• Allow full-screen / lock-screen calls (on some phones)\n\n'
            'Without this, some devices block call alerts.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Later'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Fix now'),
            ),
          ],
        ),
      );

      await prefs.setBool(_promptedKey, true);
      if (go != true || !context.mounted) return;

      try {
        if (!(await Permission.ignoreBatteryOptimizations.isGranted)) {
          await Permission.ignoreBatteryOptimizations.request();
        }
      } catch (_) {}

      try {
        if (!(await Permission.notification.isGranted)) {
          await Permission.notification.request();
        }
      } catch (_) {}

      try {
        final can = await FlutterCallkitIncoming.canUseFullScreenIntent();
        if (can != true) {
          await FlutterCallkitIncoming.requestFullIntentPermission();
        }
      } catch (_) {}

      // OEM settings fallback (Xiaomi / Oppo / Vivo often ignore the OS dialog).
      try {
        if (!(await Permission.ignoreBatteryOptimizations.isGranted)) {
          await openAppSettings();
        }
      } catch (_) {}
    } catch (_) {}
  }
}
