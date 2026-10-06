import 'package:geolocator/geolocator.dart';

/// Foreground ("when in use") location only — no background / always mode.
/// Safe for App Store and Play Store when paired with WhenInUse usage text.
class DeviceLocation {
  const DeviceLocation._();

  /// Best-effort GPS for signup / discovery. Returns null if services are off,
  /// permission is denied, or the read fails — never throws.
  static Future<Position?> tryReadForeground() async {
    try {
      final probe = await probeForeground();
      return probe.position;
    } catch (_) {
      return null;
    }
  }

  /// Same as [tryReadForeground] but exposes why location was unavailable
  /// so UI can show Enable / Grant prompts on the People tab.
  static Future<DeviceLocationProbe> probeForeground() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      return const DeviceLocationProbe(servicesDisabled: true);
    }

    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      return const DeviceLocationProbe(permissionDenied: true);
    }

    // Do not request LocationPermission.always — store policy / review risk.
    Position? pos;
    try {
      pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 2),
        ),
      );
    } catch (_) {
      pos = await Geolocator.getLastKnownPosition();
    }
    return DeviceLocationProbe(position: pos);
  }
}

class DeviceLocationProbe {
  const DeviceLocationProbe({
    this.position,
    this.servicesDisabled = false,
    this.permissionDenied = false,
  });

  final Position? position;
  final bool servicesDisabled;
  final bool permissionDenied;
}
