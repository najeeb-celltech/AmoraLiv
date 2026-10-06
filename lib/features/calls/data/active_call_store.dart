import 'package:flutter/foundation.dart';

import '../../../core/presence/presence_service.dart';

/// Tracks whether this device is currently handling a call so a second
/// incoming call can be auto-rejected as "busy" instead of stacking a new
/// ringing UI on top of an ongoing call.
///
/// Also drives [PresenceService] busy / online so other users see an orange
/// status dot while this device is on a call.
class ActiveCallStore {
  ActiveCallStore._();
  static final ActiveCallStore instance = ActiveCallStore._();

  final Set<String> _calls = <String>{};
  bool _dialing = false;

  /// Fired when the other party ends the call (via FCM `call_ended`).
  /// Call screens listen so they dismiss even if Appwrite Realtime is flaky.
  final ValueNotifier<String?> remoteEndedCallId = ValueNotifier<String?>(null);

  bool get isBusy => _dialing || _calls.isNotEmpty;

  /// The callId currently on this device, if any (best-effort).
  String? get activeCallId => _calls.isEmpty ? null : _calls.first;

  void _syncPresence() {
    PresenceService.instance.setLocalBusy(isBusy);
  }

  /// Marks the device busy while the outgoing dialer is preparing a call
  /// (before we know the callId).
  void beginDialing() {
    _dialing = true;
    _syncPresence();
  }

  void endDialing() {
    _dialing = false;
    _syncPresence();
  }

  /// Registers an in-progress call surface (incoming screen / live call).
  /// Clears the dialing flag so a completed dial does not leave [isBusy] stuck.
  void enter(String callId) {
    _dialing = false;
    if (callId.isNotEmpty) _calls.add(callId);
    _syncPresence();
  }

  void leave(String callId) {
    _calls.remove(callId);
    _syncPresence();
  }

  void notifyRemoteEnded(String callId) {
    if (callId.isEmpty) return;
    remoteEndedCallId.value = callId;
  }

  void clear() {
    _calls.clear();
    _dialing = false;
    _syncPresence();
  }
}
