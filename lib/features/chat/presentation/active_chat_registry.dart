/// Tracks which chat thread (if any) the user is currently viewing.
///
/// Used to suppress in-app alert / push handling when a new message arrives
/// for a thread the user already has open.
class ActiveChatRegistry {
  ActiveChatRegistry._();

  static String? _threadId;

  static String? get threadId => _threadId;

  static void enter(String threadId) => _threadId = threadId;

  static void leave(String threadId) {
    if (_threadId == threadId) _threadId = null;
  }

  static bool isViewing(String? threadId) =>
      threadId != null && threadId.isNotEmpty && _threadId == threadId;
}
