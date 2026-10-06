/// Global de-duplication for incoming call presentations (per isolate).
///
/// [IncomingCallListener] (Realtime), [CallkitService] (FCM background /
/// CallKit), and legacy local notifications can all see the same call.
/// Without dedupe, the user gets stacked UIs (in-app + notification).
///
/// Any presenter should call [tryClaim] before presenting and [release]
/// once dismissed. Note: the FCM background isolate has its own memory —
/// cross-isolate coordination relies on CallKit id + lifecycle rules.
class IncomingCallRegistry {
  IncomingCallRegistry._();

  static final Set<String> _active = <String>{};

  /// Returns `true` if this callId is claimed successfully. Returns `false`
  /// if another presenter has already claimed it — in which case the caller
  /// MUST NOT push the incoming call screen.
  static bool tryClaim(String callId) {
    if (callId.isEmpty) return false;
    if (_active.contains(callId)) return false;
    _active.add(callId);
    return true;
  }

  static void release(String callId) {
    _active.remove(callId);
  }

  /// True when another presenter already owns this invite.
  static bool isClaimed(String callId) =>
      callId.isNotEmpty && _active.contains(callId);
}
