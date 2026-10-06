import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../features/profile/data/profile_repository.dart';
import '../di/injector.dart';
import 'presence_status.dart';

/// Keeps [users.lastActiveAt] + [users.presenceStatus] accurate while the app
/// runs so other clients can show Online / Busy / Offline.
class PresenceService with WidgetsBindingObserver {
  PresenceService._();
  static final instance = PresenceService._();

  /// Consider a user online/busy if they heartbeated within this window.
  static const onlineWindow = Duration(minutes: 2);

  Timer? _timer;
  bool _started = false;
  bool _pulsing = false;
  bool _foreground = true;
  bool _localBusy = false;
  String? _lastWritten;

  void start() {
    if (_started) {
      unawaited(pulse());
      return;
    }
    _started = true;
    _foreground = true;
    WidgetsBinding.instance.addObserver(this);
    unawaited(pulse());
    _timer = Timer.periodic(const Duration(seconds: 45), (_) => pulse());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    if (_started) {
      WidgetsBinding.instance.removeObserver(this);
      _started = false;
    }
    unawaited(_writeOffline());
  }

  /// Driven by [ActiveCallStore] — dialing / ringing / live call.
  void setLocalBusy(bool busy) {
    if (_localBusy == busy) return;
    _localBusy = busy;
    unawaited(pulse());
  }

  Future<void> pulse() async {
    if (_pulsing) return;
    _pulsing = true;
    try {
      if (_localBusy) {
        await _writeStatus('busy');
      } else if (_foreground) {
        await _writeStatus('online');
      } else {
        await _writeOffline();
      }
    } catch (_) {
      // Not signed in / no profile yet — ignore.
    } finally {
      _pulsing = false;
    }
  }

  Future<void> _writeOffline() => _writeStatus('offline', touchActive: false);

  Future<void> _writeStatus(String status, {bool touchActive = true}) async {
    // Always refresh timestamps for online/busy; dedupe identical offline writes.
    if (_lastWritten == status && status == 'offline') return;
    try {
      await sl<ProfileRepository>().setPresenceStatus(
        status,
        touchLastActive: touchActive || status == 'online' || status == 'busy',
      );
      _lastWritten = status;
    } catch (_) {}
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _foreground = true;
      unawaited(pulse());
      _timer ??= Timer.periodic(const Duration(seconds: 45), (_) => pulse());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      _foreground = false;
      _timer?.cancel();
      _timer = null;
      // Keep "busy" while a call UI is open; otherwise go offline immediately.
      if (!_localBusy) {
        unawaited(_writeOffline());
      }
    }
  }

  static bool isOnline(DateTime? lastActiveAt, {DateTime? now}) {
    if (lastActiveAt == null) return false;
    final n = (now ?? DateTime.now()).toUtc();
    return n.difference(lastActiveAt.toUtc()) <= onlineWindow;
  }

  static PresenceKind kindFor({
    String? presenceStatus,
    DateTime? lastActiveAt,
    DateTime? now,
  }) {
    return PresenceKind.resolve(
      presenceStatus: presenceStatus,
      lastActiveAt: lastActiveAt,
      now: now,
    );
  }

  static String statusLabel(
    DateTime? lastActiveAt, {
    String? presenceStatus,
    DateTime? now,
  }) {
    final kind = kindFor(
      presenceStatus: presenceStatus,
      lastActiveAt: lastActiveAt,
      now: now,
    );
    if (kind == PresenceKind.busy) return 'Busy';
    if (kind == PresenceKind.online) return 'Online';
    if (lastActiveAt == null) return 'Offline';
    final n = (now ?? DateTime.now()).toUtc();
    final diff = n.difference(lastActiveAt.toUtc());
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes.clamp(1, 59);
      return 'Active ${m}m ago';
    }
    if (diff.inHours < 24) {
      return 'Active ${diff.inHours}h ago';
    }
    if (diff.inDays < 7) {
      return 'Active ${diff.inDays}d ago';
    }
    return 'Offline';
  }
}
