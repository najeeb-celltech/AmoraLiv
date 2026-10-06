import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/di/injector.dart';
import '../presentation/incoming_call_registry.dart';
import '../presentation/incoming_call_screen.dart';
import '../presentation/zego_call_view.dart';
import 'active_call_store.dart';
import 'call_ringtone.dart';
import 'calls_repository.dart';

/// WhatsApp-style native incoming-call UI (Android full-screen + ringtone).
///
/// Used when the app is backgrounded / killed. Foreground calls use
/// [IncomingCallScreen] via Appwrite Realtime instead — never both.
class CallkitService with WidgetsBindingObserver {
  CallkitService._();
  static final instance = CallkitService._();

  static const _pendingPrefsKey = 'amoraliv_pending_call_join_v1';

  StreamSubscription<CallEvent?>? _sub;
  bool _listening = false;
  bool _observerAttached = false;
  bool _joining = false;
  /// Call ids currently mid-join (set synchronously before any await).
  final Set<String> _joinInFlight = <String>{};
  GlobalKey<NavigatorState>? _navigatorKey;
  Timer? _pendingFlushTimer;

  /// Extra payload keyed by CallKit id (needed for timeout events that only
  /// carry the id).
  final Map<String, Map<String, String>> _extrasById = {};

  /// Calls that were answered on this device. [CallEnded] after Accept must
  /// NOT call stopCall — that would hang up the live Zego session.
  final Set<String> _joinedCallIds = <String>{};

  /// In-memory queue when Accept fires before the navigator / session is ready.
  Map<String, String>? _pendingJoin;

  Future<void> init(GlobalKey<NavigatorState> navigatorKey) async {
    _navigatorKey = navigatorKey;

    // Kill any ringtone left over from a declined CallKit session while the
    // process was dead (background isolate started it; main never got decline).
    await CallRingtone.stop();
    await _ensureListening();

    if (!_observerAttached) {
      WidgetsBinding.instance.addObserver(this);
      _observerAttached = true;
    }

    try {
      await FlutterCallkitIncoming.requestNotificationPermission({
        'title': 'Call notifications',
        'rationaleMessagePermission':
            'AmoraLiv needs notification permission to show incoming calls.',
        'postNotificationMessageRequired':
            'Please allow notifications so you can receive calls.',
      });
    } catch (_) {}

    try {
      final can = await FlutterCallkitIncoming.canUseFullScreenIntent();
      if (can != true) {
        await FlutterCallkitIncoming.requestFullIntentPermission();
      }
    } catch (_) {}

    // Cold-start after Answer: finish joining once Flutter + navigator exist.
    await _recoverAcceptedOrPending();
  }

  /// Called once HomeShell is up so a queued Answer can push ZegoCallView.
  Future<void> onAppReady() async {
    await _recoverAcceptedOrPending();
  }

  Future<void> _recoverAcceptedOrPending() async {
    // Another join is already running (Accept event / prior recover) — don't
    // stack a second ZegoCallView (that causes ZEGO 1002001 + stuck UI).
    if (_joining || _joinInFlight.isNotEmpty) return;

    // 1) Persisted accept from background isolate / early Accept event.
    final pending = await _loadPending();
    if (pending != null) {
      await _joinFromExtra(pending);
      return;
    }

    // 2) CallKit still has an accepted call (app woken by Answer).
    try {
      final active = await FlutterCallkitIncoming.activeCalls();
      final accepted = active.where((c) => c.isAccepted).toList();
      if (accepted.isNotEmpty) {
        await _joinFromExtra(_asStringMap(accepted.first.extra));
        return;
      }
      // Only clear leftover ringing UI when nothing was answered.
      if (active.isEmpty) {
        await CallRingtone.stop();
      }
    } catch (_) {
      await CallRingtone.stop();
    }
  }

  /// Attach CallKit event stream. Safe from the FCM background isolate —
  /// without this, Decline never stops the Dart ringtone when the app is dead.
  Future<void> _ensureListening() async {
    if (_listening) return;
    _listening = true;
    try {
      _sub?.cancel();
      _sub = FlutterCallkitIncoming.onEvent.listen(_onEvent);
    } catch (_) {
      _listening = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    unawaited(() async {
      try {
        final active = await FlutterCallkitIncoming.activeCalls();
        final accepted = active.where((c) => c.isAccepted).toList();
        if (accepted.isNotEmpty || _pendingJoin != null) {
          // NEVER endAllCalls here — that was killing answered calls before
          // Zego could join when the app opened from a killed state.
          await CallRingtone.stop();
          await _recoverAcceptedOrPending();
          return;
        }
        final stillRinging = active.any((c) => !c.isAccepted);
        if (!stillRinging) {
          await CallRingtone.stop();
        }
      } catch (_) {
        await CallRingtone.stop();
      }
    }());
  }

  /// Present the native full-screen ringing UI. Safe to call from the FCM
  /// background isolate.
  Future<void> showIncoming({
    required String callId,
    required String roomId,
    required String kind,
    required String callerName,
  }) async {
    if (callId.isEmpty || roomId.isEmpty) return;

    // Already on / dialing a call on this device → auto-reject as busy rather
    // than ringing a second incoming call over the active one.
    if (ActiveCallStore.instance.isBusy) {
      try {
        await sl<CallsRepository>().stopCall(callId, endReason: 'busy');
      } catch (_) {}
      return;
    }

    // CRITICAL: listen for Decline/Timeout BEFORE showing UI, including when
    // invoked from the FCM background isolate (init() never ran there).
    await _ensureListening();

    // Same-isolate dedupe (background isolate has its own memory).
    if (!IncomingCallRegistry.tryClaim(callId)) return;

    _extrasById[callId] = {
      'callId': callId,
      'roomId': roomId,
      'kind': kind,
      'callerName': callerName,
    };

    final params = CallKitParams(
      id: callId,
      nameCaller: callerName,
      appName: 'AmoraLiv',
      avatar: 'assets/branding/app_icon.png',
      handle: kind == 'video' ? 'Video call' : 'Voice call',
      type: kind == 'video' ? 1 : 0,
      duration: 45000,
      missedCallNotification: const NotificationParams(
        showNotification: true,
        isShowCallback: false,
        subtitle: 'Missed AmoraLiv call',
      ),
      extra: {
        'callId': callId,
        'roomId': roomId,
        'kind': kind,
        'callerName': callerName,
      },
      android: const AndroidParams(
        isCustomNotification: true,
        isShowLogo: false,
        ringtonePath: 'ringtone_default',
        backgroundColor: '#0F0C2C',
        actionColor: '#FA22CC',
        textColor: '#ffffff',
        // Bump channel name whenever ringtone assets change — Android freezes
        // channel sound settings after first create.
        incomingCallNotificationChannelName: 'AmoraLiv calls v5',
        missedCallNotificationChannelName: 'AmoraLiv missed calls v5',
        isShowFullLockedScreen: true,
        // false → notification path starts CallkitSoundPlayerManager.
        isFullScreen: false,
        isImportant: true,
        textAccept: 'Answer',
        textDecline: 'Decline',
      ),
      ios: const IOSParams(
        handleType: 'generic',
        supportsVideo: true,
        audioSessionMode: 'default',
        audioSessionActive: true,
        ringtonePath: 'ringtone_default',
      ),
    );

    try {
      await FlutterCallkitIncoming.showCallkitIncoming(params);
    } catch (e) {
      debugPrint('CallkitService.showIncoming failed: $e');
      IncomingCallRegistry.release(callId);
      _extrasById.remove(callId);
      await CallRingtone.stop();
    }
  }

  /// Called from [FlutterCallkitIncoming.onBackgroundMessage] when the app
  /// process was killed — Decline/timeout must still silence + reject.
  Future<void> handleBackgroundEvent(CallEvent event) async {
    await _onEvent(event);
  }

  /// Dismisses the native CallKit UI + ringtone.
  Future<void> end(String callId, {bool releaseClaim = true}) async {
    await CallRingtone.stop();
    if (callId.isEmpty) {
      try {
        await FlutterCallkitIncoming.endAllCalls();
      } catch (_) {}
      return;
    }
    _joinedCallIds.remove(callId);
    _joinInFlight.remove(callId);
    try {
      await FlutterCallkitIncoming.endCall(callId);
    } catch (_) {}
    try {
      await FlutterCallkitIncoming.hideCallkitIncoming(CallKitParams(id: callId));
    } catch (_) {}
    if (releaseClaim) IncomingCallRegistry.release(callId);
    _extrasById.remove(callId);
    await CallRingtone.stop();
  }

  Future<void> endAll() async {
    await CallRingtone.stop();
    try {
      await FlutterCallkitIncoming.endAllCalls();
    } catch (_) {}
    _extrasById.clear();
    _joinedCallIds.clear();
    _joinInFlight.clear();
    await CallRingtone.stop();
  }

  Future<void> _onEvent(CallEvent? event) async {
    if (event == null) return;

    switch (event) {
      case CallEventActionCallAccept(:final callKitParams):
        // Do NOT endCall here — that cleared the accepted call before cold
        // start could recover it. Only stop our Dart ringtone.
        await CallRingtone.stop();
        final extra = _asStringMap(callKitParams.extra);
        if ((extra['callId'] ?? '').isEmpty) {
          extra['callId'] = callKitParams.id;
        }
        // Merge cached extras if the event payload is sparse.
        final cached = _extrasById[extra['callId']] ?? _extrasById[callKitParams.id];
        if (cached != null) {
          for (final e in cached.entries) {
            if ((extra[e.key] ?? '').isEmpty) extra[e.key] = e.value;
          }
        }
        await _persistPending(extra);
        // Accept on server ASAP so the caller leaves "ringing" even while
        // Flutter UI is still booting.
        unawaited(_earlyAccept(extra['callId'] ?? ''));
        await _joinFromExtra(extra);
      case CallEventActionCallDecline(:final callKitParams):
        await _clearPending();
        await _decline(_asStringMap(callKitParams.extra), callKitParams.id);
      case CallEventActionCallTimeout(:final id):
        await _clearPending();
        final extra = _extrasById[id] ?? {'callId': id};
        await _decline(extra, id, reason: 'no_answer');
      case CallEventActionCallEnded(:final callKitParams):
        await CallRingtone.stop();
        final callId = (callKitParams.extra?['callId'] as String?) ??
            callKitParams.id;
        IncomingCallRegistry.release(callId);
        _extrasById.remove(callId);
        final joined = _joinedCallIds.contains(callId) || _joining;
        // If we have a pending join for this call, ignore "ended" from CallKit
        // UI teardown after Answer — it is not a real hangup.
        final pendingId = _pendingJoin?['callId'] ??
            (await _loadPending())?['callId'];
        if (pendingId == callId) return;
        if (!joined && callId.isNotEmpty) {
          _joinedCallIds.remove(callId);
          try {
            await sl<CallsRepository>()
                .stopCall(callId, endReason: 'ended');
          } catch (_) {}
        }
      case CallEventActionCallCallback():
        await CallRingtone.stop();
      default:
        break;
    }
  }

  Future<void> _earlyAccept(String callId) async {
    if (callId.isEmpty) return;
    try {
      await _waitForSession();
      await sl<CallsRepository>().acceptCall(callId);
    } catch (_) {}
  }

  Future<void> _decline(
    Map<String, String> extra,
    String kitId, {
    String reason = 'rejected',
  }) async {
    final callId = extra['callId'] ?? kitId;
    await CallRingtone.stop();
    try {
      if (kitId.isNotEmpty) {
        await FlutterCallkitIncoming.endCall(kitId);
      }
      if (callId.isNotEmpty && callId != kitId) {
        await FlutterCallkitIncoming.endCall(callId);
      }
    } catch (_) {}
    IncomingCallRegistry.release(callId);
    _extrasById.remove(callId);
    _extrasById.remove(kitId);
    if (callId.isEmpty) return;
    try {
      await sl<CallsRepository>().stopCall(callId, endReason: reason);
    } catch (_) {}
  }

  Future<Map<String, String>> _enrichJoinExtra(Map<String, String> raw) async {
    final extra = Map<String, String>.from(raw);
    final callId = extra['callId'] ?? '';
    if (callId.isEmpty) return extra;

    final cached = _extrasById[callId];
    if (cached != null) {
      for (final e in cached.entries) {
        if ((extra[e.key] ?? '').isEmpty) extra[e.key] = e.value;
      }
    }

    if ((extra['roomId'] ?? '').isEmpty) {
      try {
        await _waitForSession();
        final doc = await sl<CallsRepository>().getCall(callId);
        if (doc != null) {
          if (doc.roomId.isNotEmpty) extra['roomId'] = doc.roomId;
          if ((extra['kind'] ?? '').isEmpty && doc.kind.isNotEmpty) {
            extra['kind'] = doc.kind;
          }
        }
      } catch (_) {}
    }
    return extra;
  }

  Future<void> _joinFromExtra(Map<String, String> rawExtra) async {
    // Claim callId as early as possible (before awaits) so Accept + resume +
    // pending-flush cannot race into two ZegoCallView routes.
    final earlyId = (rawExtra['callId'] ?? '').trim();
    if (earlyId.isNotEmpty) {
      if (_joinedCallIds.contains(earlyId) ||
          _joinInFlight.contains(earlyId) ||
          ActiveCallStore.instance.activeCallId == earlyId) {
        debugPrint('CallkitService.join: skip duplicate for $earlyId');
        return;
      }
      _joinInFlight.add(earlyId);
    }

    try {
      final extra = await _enrichJoinExtra(rawExtra);
      final callId = extra['callId'] ?? '';
      final roomId = extra['roomId'] ?? '';
      final kind = extra['kind'] ?? 'audio';
      final callerName = extra['callerName'] ?? 'Incoming call';
      if (callId.isEmpty) {
        await _clearPending();
        return;
      }
      // Sparse Accept payload — keep pending and retry (do NOT wipe join state).
      if (roomId.isEmpty) {
        debugPrint('CallkitService.join: roomId missing — enrich/retry');
        _pendingJoin = Map<String, String>.from(extra);
        await _persistPending(extra);
        _schedulePendingFlush();
        return;
      }
      if (_joinedCallIds.contains(callId)) return;
      if (_joining && (_pendingJoin?['callId'] ?? '') == callId) return;

      _pendingJoin = Map<String, String>.from(extra);
      await _persistPending(extra);
      await CallRingtone.stop();

      // Keep claim so Realtime / FCM won't also push IncomingCallScreen.
      IncomingCallRegistry.tryClaim(callId);

      // Wait until navigator exists (HomeShell after session bootstrap).
      final nav = await _waitForNavigator();
      if (nav == null) {
        debugPrint('CallkitService.join: navigator not ready — will retry');
        _schedulePendingFlush();
        return;
      }

      // Already showing this live call — never push a second engine/login.
      if (ActiveCallStore.instance.activeCallId == callId) {
        await _clearPending();
        return;
      }

      _joining = true;
      try {
        await _waitForSession();

        final repo = sl<CallsRepository>();
        final needed = kind == 'video'
            ? [Permission.microphone, Permission.camera]
            : [Permission.microphone];
        final statuses = await needed.request();
        if (statuses.values.any((s) => !s.isGranted)) {
          debugPrint('CallkitService.join: mic/camera denied');
          try {
            await FlutterCallkitIncoming.endCall(callId);
          } catch (_) {}
          try {
            await repo.stopCall(callId, endReason: 'permission_denied');
          } catch (_) {}
          await _clearPending();
          return;
        }

        final creds = await repo.tokenForRoom(roomId: roomId, kind: kind);
        try {
          await repo.acceptCall(callId);
        } catch (_) {
          // Already accepted / not ringing — still try to join the room.
        }

        // Re-check after awaits — another path may have already pushed.
        if (_joinedCallIds.contains(callId) ||
            ActiveCallStore.instance.activeCallId == callId) {
          await _clearPending();
          return;
        }

        _joinedCallIds.add(callId);
        try {
          await FlutterCallkitIncoming.setCallConnected(callId);
        } catch (_) {}

        // Hide CallKit UI after we know we can push the live call screen.
        try {
          await FlutterCallkitIncoming.hideCallkitIncoming(
            CallKitParams(id: callId),
          );
        } catch (_) {}

        final currentNav = _navigatorKey?.currentState ?? nav;
        await currentNav.push(MaterialPageRoute(
          builder: (_) => ZegoCallView(
            callId: callId,
            roomId: roomId,
            token: creds.token,
            appId: creds.appId,
            zegoUserId: creds.userId,
            kind: kind,
            remoteName: callerName,
            isCaller: false,
          ),
          fullscreenDialog: true,
        ));
        await _clearPending();
      } catch (e) {
        debugPrint('CallkitService.join failed: $e');
        _joinedCallIds.remove(callId);
        // Do NOT fall back to IncomingCallScreen after Answer — that leaves
        // the user stuck on a ringing UI they already accepted.
        try {
          await FlutterCallkitIncoming.endCall(callId);
        } catch (_) {}
        try {
          await sl<CallsRepository>()
              .stopCall(callId, endReason: 'join_failed');
        } catch (_) {}
        await _clearPending();
        final currentNav = _navigatorKey?.currentState;
        if (currentNav != null && currentNav.mounted) {
          ScaffoldMessenger.maybeOf(currentNav.context)?.showSnackBar(
            const SnackBar(content: Text('Could not join the call. Please try again.')),
          );
        }
      } finally {
        _joining = false;
        IncomingCallRegistry.release(callId);
        _extrasById.remove(callId);
      }
    } finally {
      if (earlyId.isNotEmpty) _joinInFlight.remove(earlyId);
      final id = (rawExtra['callId'] ?? '').trim();
      if (id.isNotEmpty) _joinInFlight.remove(id);
    }
  }

  void _schedulePendingFlush() {
    _pendingFlushTimer?.cancel();
    var attempts = 0;
    _pendingFlushTimer = Timer.periodic(const Duration(milliseconds: 400), (t) async {
      attempts++;
      if (attempts > 75) {
        t.cancel();
        return;
      }
      final pending = _pendingJoin ?? await _loadPending();
      if (pending == null) {
        t.cancel();
        return;
      }
      if (_navigatorKey?.currentState == null) return;
      t.cancel();
      await _joinFromExtra(pending);
    });
  }

  Future<NavigatorState?> _waitForNavigator() async {
    for (var i = 0; i < 40; i++) {
      final nav = _navigatorKey?.currentState;
      if (nav != null) return nav;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    return _navigatorKey?.currentState;
  }

  Future<void> _waitForSession() async {
    for (var i = 0; i < 40; i++) {
      try {
        await sl<AppwriteService>().account.get();
        return;
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    }
  }

  Future<void> _persistPending(Map<String, String> extra) async {
    _pendingJoin = Map<String, String>.from(extra);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_pendingPrefsKey, jsonEncode(extra));
    } catch (_) {}
  }

  Future<Map<String, String>?> _loadPending() async {
    if (_pendingJoin != null) return _pendingJoin;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_pendingPrefsKey);
      if (raw == null || raw.isEmpty) return null;
      final map = (jsonDecode(raw) as Map).cast<String, dynamic>();
      final out = map.map((k, v) => MapEntry(k, v?.toString() ?? ''));
      if ((out['callId'] ?? '').isEmpty || (out['roomId'] ?? '').isEmpty) {
        return null;
      }
      _pendingJoin = out;
      return out;
    } catch (_) {
      return null;
    }
  }

  Future<void> _clearPending() async {
    _pendingJoin = null;
    _pendingFlushTimer?.cancel();
    _pendingFlushTimer = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_pendingPrefsKey);
    } catch (_) {}
  }

  Map<String, String> _asStringMap(dynamic raw) {
    if (raw is! Map) return {};
    return raw.map((k, v) => MapEntry(k.toString(), v?.toString() ?? ''));
  }

  void dispose() {
    _pendingFlushTimer?.cancel();
    _sub?.cancel();
    _sub = null;
    _listening = false;
    if (_observerAttached) {
      WidgetsBinding.instance.removeObserver(this);
      _observerAttached = false;
    }
  }
}
