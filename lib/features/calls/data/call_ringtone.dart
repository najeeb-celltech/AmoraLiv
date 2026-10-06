import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';

/// Plays / stops the platform ringtone for an incoming call UI, and a separate
/// PSTN-style ringback tone for the *caller* while waiting for answer.
class CallRingtone {
  CallRingtone._();

  static final _player = FlutterRingtonePlayer();
  static bool _playing = false;
  static bool _ringback = false;

  static Future<void> start() async {
    if (_playing) return;
    _playing = true;
    _ringback = false;
    try {
      // asAlarm uses the alarm audio stream so OEM silent / DND modes are
      // less likely to mute an incoming call when the app is backgrounded.
      await _player.playRingtone(looping: true, volume: 1.0, asAlarm: true);
    } catch (_) {
      try {
        await _player.playRingtone(looping: true, volume: 1.0);
      } catch (_) {
        _playing = false;
      }
    }
  }

  /// Classic phone "tring-tring" feedback for the *caller* — dual-tone
  /// ringback (440+480 Hz), not the system ringtone the callee hears.
  static Future<void> startRingback() async {
    if (_playing) return;
    _playing = true;
    _ringback = true;
    try {
      await _player.play(
        fromAsset: 'assets/sounds/ringback.wav',
        looping: true,
        volume: 0.55,
      );
    } catch (_) {
      // Last resort: short notification beeps (still not the full ringtone).
      try {
        await _player.playNotification(looping: true, volume: 0.35);
      } catch (_) {
        _playing = false;
        _ringback = false;
      }
    }
  }

  /// Always hits the native stop — ignore the Dart [_playing] flag because
  /// the ringtone may have been started from the FCM background isolate.
  static Future<void> stop() async {
    _playing = false;
    _ringback = false;
    for (var i = 0; i < 3; i++) {
      try {
        await _player.stop();
      } catch (_) {}
      if (i < 2) {
        try {
          await Future<void>.delayed(Duration(milliseconds: 60 * (i + 1)));
        } catch (_) {}
      }
    }
  }

  /// Whether the currently playing sound is the caller's ringback (not the
  /// incoming ringtone). Useful for debugging.
  static bool get isRingback => _ringback;
}
