import 'package:flutter/services.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';

/// In-app message alert sounds.
///
/// - [tick]: soft click when the user is already inside that chat
/// - [message]: clearer notification tone when the app is open but the user
///   is on another screen / another chat
class MessageSounds {
  MessageSounds._();

  static final _player = FlutterRingtonePlayer();
  static DateTime? _lastTick;
  static DateTime? _lastMessage;

  /// Soft "tic" for messages arriving in the open chat thread.
  static Future<void> tick() async {
    final now = DateTime.now();
    if (_lastTick != null && now.difference(_lastTick!) < const Duration(milliseconds: 400)) {
      return;
    }
    _lastTick = now;
    try {
      HapticFeedback.selectionClick();
      await SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  /// Distinct message tone when the user is elsewhere in the app.
  static Future<void> message() async {
    final now = DateTime.now();
    if (_lastMessage != null &&
        now.difference(_lastMessage!) < const Duration(milliseconds: 800)) {
      return;
    }
    _lastMessage = now;
    try {
      HapticFeedback.mediumImpact();
      await _player.playNotification(volume: 0.85, looping: false);
    } catch (_) {
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
  }
}
