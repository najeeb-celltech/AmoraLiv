import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/injector.dart';
import '../data/notifications_repository.dart';

/// Lets non-Riverpod code (PushService) bump the bell without a Ref.
class UnreadNotificationsBridge {
  static void Function()? _bump;
  static void Function()? _refresh;

  static void attach({
    required void Function() bump,
    required void Function() refresh,
  }) {
    _bump = bump;
    _refresh = refresh;
  }

  static void detach() {
    _bump = null;
    _refresh = null;
  }

  static void bump() => _bump?.call();
  static void refresh() => _refresh?.call();
}

/// Unread inbox count for bell badges.
final unreadNotificationsProvider =
    StateNotifierProvider<UnreadNotificationsController, int>((ref) {
  final c = UnreadNotificationsController();
  UnreadNotificationsBridge.attach(
    bump: c.bumpLocal,
    refresh: () {
      c.refresh();
    },
  );
  ref.onDispose(UnreadNotificationsBridge.detach);
  return c;
});

class UnreadNotificationsController extends StateNotifier<int> {
  UnreadNotificationsController() : super(0);

  Future<void> refresh() async {
    try {
      final list = await sl<NotificationsRepository>().list(limit: 20);
      state = list.where((n) => n.readAt == null).length;
    } catch (_) {
      // Keep last known count on errors (e.g. offline).
    }
  }

  void bumpLocal() {
    state = state + 1;
  }

  void clearLocal() => state = 0;
}
