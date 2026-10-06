import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/di/injector.dart';
import '../../../core/env/app_env.dart';
import '../data/active_call_store.dart';
import '../data/call_notification_service.dart';
import '../data/call_ringtone.dart';
import '../data/callkit_service.dart';
import 'calls_providers.dart';
import 'incoming_call_registry.dart';
import 'incoming_call_screen.dart';

/// Cached auth-id → display-name lookups so we don't hit the users collection
/// for every incoming-call event. Small in practice (a handful of contacts).
final Map<String, String> _nameCache = {};

/// Widget that listens to Appwrite realtime for incoming call documents
/// addressed to the current user and pops up [IncomingCallScreen].
class IncomingCallListener extends ConsumerStatefulWidget {
  final Widget child;
  const IncomingCallListener({super.key, required this.child});

  @override
  ConsumerState<IncomingCallListener> createState() => _IncomingCallListenerState();
}

class _IncomingCallListenerState extends ConsumerState<IncomingCallListener> {
  RealtimeSubscription? _sub;
  String? _myId;
  bool _presenting = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final svc = sl<AppwriteService>();
      _myId = (await svc.account.get()).$id;
      _sub = svc.realtime.subscribe([
        'databases.${AppEnv.databaseId}.collections.${AppEnv.callsCollection}.documents',
      ]);
      _sub!.stream.listen(_onEvent);
    } catch (_) {
      // Not authenticated — no-op.
    }
  }

  Future<void> _onEvent(RealtimeMessage msg) async {
    final payload = msg.payload;
    final calleeId = payload['calleeId'] as String?;
    final callerId = payload['callerId'] as String?;
    final status = payload['status'] as String?;
    final callId = payload['\$id'] as String? ?? '';
    if (_myId == null) return;

    // Caller cancelled / call finished while we may still be ringing (CallKit).
    final isUpdate = msg.events.any((e) => e.endsWith('.update'));
    if (isUpdate) {
      final involvesMe = calleeId == _myId || callerId == _myId;
      if (!involvesMe || callId.isEmpty) return;
      if (status == 'ended' || status == 'missed' || status == 'rejected') {
        await CallRingtone.stop();
        await CallkitService.instance.end(callId);
        try {
          await CallNotificationService.instance.cancelIncomingCall();
        } catch (_) {}
      }
      return;
    }

    final isCreate = msg.events.any((e) => e.endsWith('.create'));
    if (!isCreate) return;
    if (calleeId == null || calleeId != _myId) return;
    if (status != 'ringing') return;

    final roomId = payload['zegoRoomId'] as String? ?? '';
    final kind = payload['kind'] as String? ?? 'audio';
    final callerAuthId = callerId ?? '';
    if (callId.isEmpty || roomId.isEmpty) return;

    // Already presenting another invite, or on / dialing a call → reject as
    // busy (never silently drop — that leaves the ringing doc alive server-side
    // and blocks every later call via isUserBusy).
    if (_presenting || ActiveCallStore.instance.isBusy) {
      try {
        await ref
            .read(callsRepositoryProvider)
            .stopCall(callId, endReason: 'busy');
      } catch (_) {}
      return;
    }

    // Backgrounded: FCM → CallKit owns the WhatsApp-style UI. Showing an
    // in-app route underneath would create a second "incoming call" later.
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      final callerName = await _lookupName(callerAuthId);
      await CallkitService.instance.showIncoming(
        callId: callId,
        roomId: roomId,
        kind: kind,
        callerName: callerName,
      );
      return;
    }

    // Global claim so FCM / CallKit don't also present this call.
    if (!IncomingCallRegistry.tryClaim(callId)) return;

    _presenting = true;
    try {
      final callerName = await _lookupName(callerAuthId);

      final creds = await ref
          .read(callsRepositoryProvider)
          .tokenForRoom(roomId: roomId, kind: kind);

      if (!mounted) {
        IncomingCallRegistry.release(callId);
        try {
          await ref
              .read(callsRepositoryProvider)
              .stopCall(callId, endReason: 'nav_unavailable');
        } catch (_) {}
        return;
      }
      // Dismiss any CallKit / local notification — in-app UI is enough.
      await CallkitService.instance.end(callId, releaseClaim: false);
      await CallNotificationService.instance.cancelIncomingCall();
      if (!mounted) return;
      await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
        builder: (_) => IncomingCallScreen(
          callId: callId,
          roomId: roomId,
          kind: kind,
          callerName: callerName,
          token: creds.token,
          appId: creds.appId,
          zegoUserId: creds.userId,
        ),
        fullscreenDialog: true,
      ));
    } catch (_) {
    } finally {
      _presenting = false;
      IncomingCallRegistry.release(callId);
    }
  }

  Future<String> _lookupName(String authId) async {
    if (authId.isEmpty) return 'Unknown';
    final cached = _nameCache[authId];
    if (cached != null) return cached;
    try {
      final svc = sl<AppwriteService>();
      final res = await svc.databases.listDocuments(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.usersCollection,
        queries: [Query.equal('authId', authId), Query.limit(1)],
      );
      if (res.documents.isEmpty) return 'Unknown';
      final name = (res.documents.first.data['displayName'] as String?)?.trim();
      final finalName = (name == null || name.isEmpty) ? 'AmoraLiv user' : name;
      _nameCache[authId] = finalName;
      return finalName;
    } catch (_) {
      return 'AmoraLiv user';
    }
  }

  @override
  void dispose() {
    _sub?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
