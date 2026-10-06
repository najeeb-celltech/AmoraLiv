import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/di/injector.dart';
import '../presentation/incoming_call_registry.dart';
import '../presentation/incoming_call_screen.dart';
import 'call_ringtone.dart';
import 'callkit_service.dart';
import 'calls_repository.dart';

typedef CallNavKey = GlobalKey<NavigatorState>;
typedef OpenChatCallback = void Function(String senderId, String displayName);

/// Local notifications for:
///  - full-screen / heads-up incoming calls (background / killed)
///  - chat message pushes (backup when FCM data arrives in the background)
///
/// Channel IDs must stay in sync with `fcm-send`.
class CallNotificationService {
  CallNotificationService._();
  static final instance = CallNotificationService._();

  /// v2 — ringtone audio attributes (v1 channels can't change sound after create).
  static const callChannelId = 'incoming_calls_v2';
  static const callChannelName = 'Incoming calls';
  static const chatChannelId = 'chat_messages_v1';
  static const chatChannelName = 'Messages';
  static const socialChannelId = 'social_alerts_v1';
  static const socialChannelName = 'Likes & comments';

  static const _callNotificationId = 77001;
  static const _chatNotificationIdBase = 78000;
  static const _socialNotificationIdBase = 79000;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _ready = false;
  CallNavKey? _navigatorKey;
  OpenChatCallback? onOpenChat;

  void attachNavigator(CallNavKey key) => _navigatorKey = key;

  Future<void> init({CallNavKey? navigatorKey}) async {
    if (navigatorKey != null) _navigatorKey = navigatorKey;
    if (_ready) return;

    // Must be a white-on-transparent status icon (not the full-color launcher).
    const androidInit = AndroidInitializationSettings('ic_stat_amoraliv');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      settings: const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: _onResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        callChannelId,
        callChannelName,
        description: 'Incoming voice and video calls',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
      ),
    );

    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        chatChannelId,
        chatChannelName,
        description: 'New chat messages',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.notification,
      ),
    );

    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        socialChannelId,
        socialChannelName,
        description: 'Likes, comments, and follows',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        audioAttributesUsage: AudioAttributesUsage.notification,
      ),
    );

    await android?.requestNotificationsPermission();
    try {
      await android?.requestFullScreenIntentPermission();
    } catch (_) {}

    _ready = true;

    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true &&
        launch?.notificationResponse != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _onResponse(launch!.notificationResponse!);
      });
    }
  }

  Future<void> showIncomingCall({
    required String callId,
    required String roomId,
    required String kind,
    required String callerName,
  }) async {
    if (!_ready) await init();

    final payload = jsonEncode({
      'type': 'incoming_call',
      'callId': callId,
      'roomId': roomId,
      'kind': kind,
      'callerName': callerName,
    });

    final android = AndroidNotificationDetails(
      callChannelId,
      callChannelName,
      channelDescription: 'Incoming voice and video calls',
      icon: 'ic_stat_amoraliv',
      color: const Color(0xFFFA22CC),
      importance: Importance.max,
      priority: Priority.max,
      category: AndroidNotificationCategory.call,
      fullScreenIntent: true,
      ongoing: true,
      autoCancel: false,
      visibility: NotificationVisibility.public,
      playSound: true,
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
      actions: const <AndroidNotificationAction>[
        AndroidNotificationAction(
          'decline',
          'Decline',
          cancelNotification: true,
          showsUserInterface: false,
        ),
        AndroidNotificationAction(
          'accept',
          'Answer',
          cancelNotification: true,
          showsUserInterface: true,
        ),
      ],
    );

    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
      categoryIdentifier: 'INCOMING_CALL',
    );

    await _plugin.show(
      id: _callNotificationId,
      title: 'Incoming ${kind == 'video' ? 'video' : 'voice'} call',
      body: callerName,
      notificationDetails: NotificationDetails(android: android, iOS: ios),
      payload: payload,
    );
  }

  Future<void> showChatMessage({
    required String threadId,
    required String senderId,
    required String title,
    required String body,
  }) async {
    if (!_ready) await init();

    final payload = jsonEncode({
      'type': 'new_message',
      'threadId': threadId,
      'senderId': senderId,
      'senderName': title,
    });

    final id = _chatNotificationIdBase + (threadId.hashCode & 0x0FFF);

    final android = AndroidNotificationDetails(
      chatChannelId,
      chatChannelName,
      channelDescription: 'New chat messages',
      icon: 'ic_stat_amoraliv',
      color: const Color(0xFFFA22CC),
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.message,
      playSound: true,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(body, contentTitle: title),
    );

    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: android, iOS: ios),
      payload: payload,
    );
  }

  /// Foreground / backup tray alert for likes, comments, follows, admin, etc.
  Future<void> showSocialAlert({
    required String type,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    if (!_ready) await init();

    final payload = jsonEncode({
      'type': type,
      ...?data?.map((k, v) => MapEntry(k, v?.toString() ?? '')),
    });

    final id = _socialNotificationIdBase +
        ((type.hashCode ^ title.hashCode ^ DateTime.now().millisecond) & 0x0FFF);

    final android = AndroidNotificationDetails(
      socialChannelId,
      socialChannelName,
      channelDescription: 'Likes, comments, and follows',
      icon: 'ic_stat_amoraliv',
      color: const Color(0xFFFA22CC),
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.social,
      playSound: true,
      enableVibration: true,
      styleInformation: BigTextStyleInformation(body, contentTitle: title),
    );

    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: android, iOS: ios),
      payload: payload,
    );
  }

  Future<void> cancelIncomingCall() async {
    try {
      await _plugin.cancel(id: _callNotificationId);
    } catch (_) {}
  }

  void _onResponse(NotificationResponse response) {
    final action = response.actionId;
    final raw = response.payload;
    if (raw == null || raw.isEmpty) return;

    Map<String, dynamic> data;
    try {
      data = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }

    final type = data['type'] as String? ?? '';
    if (type == 'incoming_call') {
      if (action == 'decline') {
        final callId = data['callId'] as String? ?? '';
        // Stop every ringing surface — local notif, CallKit, Dart ringtone.
        unawaited(() async {
          try {
            await CallRingtone.stop();
          } catch (_) {}
          try {
            await cancelIncomingCall();
          } catch (_) {}
          try {
            await CallkitService.instance.end(callId);
          } catch (_) {}
          if (callId.isNotEmpty) {
            try {
              await sl<CallsRepository>()
                  .stopCall(callId, endReason: 'rejected');
            } catch (_) {}
          }
        }());
        return;
      }
      _openIncomingCall(data);
      return;
    }

    if (type == 'new_message') {
      _openChat(data);
    }
  }

  Future<void> _openIncomingCall(Map<String, dynamic> data) async {
    final callId = data['callId'] as String?;
    final roomId = data['roomId'] as String?;
    if (callId == null || roomId == null) return;
    final kind = (data['kind'] as String?) ?? 'audio';
    final callerName = (data['callerName'] as String?) ?? 'Incoming call';

    if (!IncomingCallRegistry.tryClaim(callId)) return;

    try {
      await cancelIncomingCall();
      final creds =
          await sl<CallsRepository>().tokenForRoom(roomId: roomId, kind: kind);
      final nav = _navigatorKey?.currentState;
      if (nav == null) {
        IncomingCallRegistry.release(callId);
        return;
      }
      await nav.push(MaterialPageRoute(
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
    } catch (e) {
      debugPrint('CallNotificationService.open failed: $e');
    } finally {
      IncomingCallRegistry.release(callId);
    }
  }

  void _openChat(Map<String, dynamic> data) {
    final senderId = data['senderId'] as String?;
    if (senderId == null || senderId.isEmpty) return;
    final name = (data['senderName'] as String?) ?? 'Chat';
    onOpenChat?.call(senderId, name);
  }
}

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  // Payload is re-read via getNotificationAppLaunchDetails on cold start.
}
