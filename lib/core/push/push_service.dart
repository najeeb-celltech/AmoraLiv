import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../../features/calls/data/active_call_store.dart';
import '../../features/calls/data/call_notification_service.dart';
import '../../features/calls/data/call_reliability_service.dart';
import '../../features/calls/data/call_ringtone.dart';
import '../../features/calls/data/callkit_service.dart';
import '../../features/calls/presentation/incoming_call_registry.dart';
import '../../features/chat/presentation/active_chat_registry.dart';
import '../../features/chat/presentation/chat_thread_screen.dart';
import '../../features/live/presentation/open_live_room.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/notifications/presentation/unread_notifications_provider.dart';
import '../../features/profile/data/profile_repository.dart';
import '../../features/wallet/presentation/wallet_providers.dart';
import '../../firebase_options.dart';
import '../di/injector.dart';
import '../env/app_env.dart';
import 'message_sounds.dart';

/// Wires FCM ⇢ AmoraLiv:
///  - initializes Firebase Messaging + notification channels
///  - stores the FCM token onto the user's profile
///  - routes incoming call + new message + social payloads
class PushService {
  PushService._();
  static final instance = PushService._();

  FirebaseMessaging? _messaging;
  bool _initialized = false;

  static const _socialTypes = {
    'new_like',
    'new_comment',
    'new_follow',
    'admin',
    'purchase_success',
    'insufficient_coins',
    'payout_update',
    'referral_bonus',
    'referral_joined',
    'referral_welcome',
    'report_response',
    'live_invite',
  };

  Future<void> init(GlobalKey<NavigatorState> navigatorKey) async {
    if (_initialized) return;
    _initialized = true;

    try {
      final notif = CallNotificationService.instance;
      await notif.init(navigatorKey: navigatorKey);
      notif.onOpenChat = (senderId, name) {
        navigatorKey.currentState?.push(MaterialPageRoute(
          builder: (_) => ChatThreadScreen(
            otherAuthId: senderId,
            otherDisplayName: name,
          ),
        ));
      };
    } catch (e) {
      debugPrint('PushService: local notifications init failed: $e');
    }

    try {
      if (AppEnv.enablePrivateCalls) {
        await CallkitService.instance.init(navigatorKey);
      }
    } catch (e) {
      debugPrint('PushService: CallKit init failed: $e');
    }

    try {
      if (AppEnv.enablePrivateCalls) {
        await CallReliabilityService.instance.ensureBasicPermissions();
      }
    } catch (e) {
      debugPrint('PushService: call reliability perms failed: $e');
    }

    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      _messaging = FirebaseMessaging.instance;
    } catch (e) {
      debugPrint('PushService: Firebase not configured, skipping push init. $e');
      return;
    }

    final messaging = _messaging!;
    try {
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        criticalAlert: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;

      await _persistToken(await messaging.getToken());
      messaging.onTokenRefresh.listen(_persistToken);

      FirebaseMessaging.onMessage
          .listen((msg) => _handle(msg, navigatorKey, foreground: true));
      FirebaseMessaging.onMessageOpenedApp
          .listen((msg) => _handle(msg, navigatorKey, foreground: false));

      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        _handle(initial, navigatorKey, foreground: false);
      }
    } catch (e) {
      debugPrint('PushService: messaging init failed: $e');
    }
  }

  Future<void> _persistToken(String? token) async {
    if (token == null || token.isEmpty) return;
    try {
      await sl<ProfileRepository>().setFcmToken(token);
      debugPrint('PushService: FCM token saved');
    } catch (e) {
      debugPrint('PushService: FCM token save failed: $e');
    }
  }

  /// Call after login / session restore so this phone is wired to the new user.
  Future<void> bindCurrentUser() async {
    final messaging = _messaging;
    if (messaging == null) return;
    try {
      await _persistToken(await messaging.getToken());
    } catch (e) {
      debugPrint('PushService: bindCurrentUser failed: $e');
    }
  }

  /// Call before deleting the Appwrite session on logout.
  /// Clears the profile token, invalidates the device token, and dismisses
  /// any CallKit / incoming UI so the next account doesn't get the old user's
  /// calls/notifications.
  Future<void> unbindForLogout() async {
    try {
      await sl<ProfileRepository>().clearFcmToken();
    } catch (e) {
      debugPrint('PushService: clearFcmToken failed: $e');
    }
    try {
      ActiveCallStore.instance.clear();
      await CallRingtone.stop();
      await CallkitService.instance.endAll();
      await CallNotificationService.instance.cancelIncomingCall();
    } catch (_) {}
    try {
      await _messaging?.deleteToken();
    } catch (e) {
      debugPrint('PushService: deleteToken failed: $e');
    }
  }

  void _handle(
    RemoteMessage msg,
    GlobalKey<NavigatorState> navigatorKey, {
    required bool foreground,
  }) async {
    final data = msg.data;
    final type = data['type'] as String? ?? '';

    if (type == 'incoming_call') {
      if (!AppEnv.enablePrivateCalls) return;
      // Background/killed → firebaseMessagingBackgroundHandler + CallKit.
      // Foreground: Realtime owns the in-app IncomingCallScreen. Give it a
      // short head start so we don't flash a native Answer notification while
      // the app is already open (that race caused empty / failed joins).
      if (foreground) {
        final callId = data['callId'] as String? ?? '';
        final roomId = data['roomId'] as String? ?? '';
        if (callId.isEmpty || roomId.isEmpty) return;
        if (ActiveCallStore.instance.isBusy) return;

        final lifecycle = WidgetsBinding.instance.lifecycleState;
        final appOpen = lifecycle == null || lifecycle == AppLifecycleState.resumed;
        if (appOpen) {
          await Future<void>.delayed(const Duration(milliseconds: 1400));
          if (IncomingCallRegistry.isClaimed(callId)) return;
          if (ActiveCallStore.instance.isBusy) return;
        }

        if (!IncomingCallRegistry.tryClaim(callId)) return;
        IncomingCallRegistry.release(callId);
        unawaited(CallkitService.instance.showIncoming(
          callId: callId,
          roomId: roomId,
          kind: data['kind'] as String? ?? 'audio',
          callerName: data['callerName'] as String? ??
              msg.notification?.title ??
              'Incoming call',
        ));
      }
      return;
    }

    if (type == 'call_ended') {
      final callId = data['callId'] as String? ?? '';
      try {
        await CallRingtone.stop();
        if (callId.isNotEmpty) {
          // Notify live call / ringing screens so they pop even when
          // Appwrite Realtime drops the status update.
          ActiveCallStore.instance.notifyRemoteEnded(callId);
          await CallkitService.instance.end(callId);
        } else {
          await CallkitService.instance.endAll();
        }
        await CallNotificationService.instance.cancelIncomingCall();
      } catch (_) {}
      return;
    }

    if (type == 'live_invite') {
      if (foreground) {
        try {
          await CallNotificationService.instance.showSocialAlert(
            type: type,
            title: msg.notification?.title ??
                data['title'] as String? ??
                'Live invite',
            body: msg.notification?.body ??
                data['body'] as String? ??
                'You were invited onto a live.',
            data: data,
          );
        } catch (_) {}
        UnreadNotificationsBridge.bump();
        return;
      }
      final roomId = data['roomId'] as String? ?? '';
      final nav = navigatorKey.currentState;
      if (nav == null || roomId.isEmpty) return;
      unawaited(openLiveRoomByIdFromNav(nav, roomId, hostInvited: true));
      return;
    }

    if (type == 'new_message') {
      await _handleNewMessage(msg, data, navigatorKey, foreground: foreground);
      return;
    }

    if (_socialTypes.contains(type) || type.isEmpty && msg.notification != null) {
      await _handleSocial(msg, data, navigatorKey, foreground: foreground);
    }
  }

  Future<void> _handleSocial(
    RemoteMessage msg,
    Map<String, dynamic> data,
    GlobalKey<NavigatorState> navigatorKey, {
    required bool foreground,
  }) async {
    final type = data['type'] as String? ?? 'admin';
    final title = msg.notification?.title ??
        data['title'] as String? ??
        _defaultTitle(type);
    final body = msg.notification?.body ?? data['body'] as String? ?? '';

    if (type == 'referral_bonus' ||
        type == 'referral_joined' ||
        type == 'purchase_success' ||
        type == 'payout_update') {
      WalletRefreshBridge.bump();
    }

    if (foreground) {
      // OS suppresses FCM notification UI while the app is open — show local.
      try {
        await CallNotificationService.instance.showSocialAlert(
          type: type,
          title: title,
          body: body,
          data: data,
        );
      } catch (e) {
        debugPrint('PushService: social local notif failed: $e');
      }
      UnreadNotificationsBridge.bump();
      return;
    }

    // Tapped from tray while backgrounded.
    final nav = navigatorKey.currentState;
    if (nav == null) return;
    nav.push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
  }

  String _defaultTitle(String type) {
    switch (type) {
      case 'new_like':
        return 'New like';
      case 'new_comment':
        return 'New comment';
      case 'new_follow':
        return 'New follower';
      case 'report_response':
        return 'Update on your report';
      case 'referral_bonus':
        return 'Referral reward';
      case 'referral_joined':
        return 'Someone joined with your invite';
      case 'referral_welcome':
        return 'Add coins & unlock AmoraLiv';
      case 'purchase_success':
        return 'Coins added';
      case 'live_invite':
        return 'Live invite';
      default:
        return 'AmoraLiv';
    }
  }

  Future<void> _handleNewMessage(
    RemoteMessage msg,
    Map<String, dynamic> data,
    GlobalKey<NavigatorState> navigatorKey, {
    required bool foreground,
  }) async {
    final threadId = data['threadId'] as String?;
    final senderId = data['senderId'] as String?;

    if (foreground) {
      if (ActiveChatRegistry.isViewing(threadId)) {
        await MessageSounds.tick();
      } else {
        await MessageSounds.message();
      }
      return;
    }

    if (senderId == null || senderId.isEmpty) return;
    if (ActiveChatRegistry.isViewing(threadId)) return;
    final name = data['senderName'] as String? ??
        msg.notification?.title ??
        'Chat';
    final nav = navigatorKey.currentState;
    if (nav == null) return;
    nav.push(MaterialPageRoute(
      builder: (_) => ChatThreadScreen(
        otherAuthId: senderId,
        otherDisplayName: name,
      ),
    ));
  }
}
