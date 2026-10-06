import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

import '../../features/calls/data/call_notification_service.dart';
import '../../features/calls/data/call_ringtone.dart';
import '../../features/calls/data/callkit_service.dart';
import '../../firebase_options.dart';
import '../di/injector.dart';
import '../env/app_env.dart';

/// Top-level FCM background handler.
///
/// Incoming calls are sent as **data-only** so this handler runs even when the
/// app is killed/backgrounded, and we can raise a WhatsApp-style CallKit UI
/// (full-screen + ringtone) instead of a plain tray notification.
///
/// Chat messages still use a notification+data payload (shown by the OS); this
/// handler is a backup for data-only chat deliveries.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (_) {}

  // CallKit Decline / busy reject needs CallsRepository → Appwrite session.
  // Background isolates start without main()'s DI wiring.
  try {
    configureDependencies();
  } catch (_) {}

  final data = message.data;
  final type = data['type'] ?? '';

  if (type == 'incoming_call') {
    if (!AppEnv.enablePrivateCalls) return;
    final callId = data['callId'] ?? '';
    final roomId = data['roomId'] ?? '';
    if (callId.isEmpty || roomId.isEmpty) return;
    // showIncoming attaches the CallKit event listener so Decline stops ringtone.
    await CallkitService.instance.showIncoming(
      callId: callId,
      roomId: roomId,
      kind: data['kind'] ?? 'audio',
      callerName: data['callerName'] ??
          message.notification?.title ??
          'Incoming call',
    );
    return;
  }

  // Caller cancelled / peer hung up while we were still ringing.
  if (type == 'call_ended') {
    final callId = data['callId'] ?? '';
    await CallRingtone.stop();
    if (callId.isNotEmpty) {
      await CallkitService.instance.end(callId);
    } else {
      await CallkitService.instance.endAll();
    }
    try {
      await CallNotificationService.instance.cancelIncomingCall();
    } catch (_) {}
    return;
  }

  if (type == 'new_message') {
    try {
      await CallNotificationService.instance.init();
    } catch (_) {
      return;
    }
    final threadId = data['threadId'] ?? '';
    final senderId = data['senderId'] ?? '';
    if (threadId.isEmpty || senderId.isEmpty) return;
    await CallNotificationService.instance.showChatMessage(
      threadId: threadId,
      senderId: senderId,
      title: data['senderName'] ??
          message.notification?.title ??
          'New message',
      body: message.notification?.body ?? data['text'] ?? 'Open to read',
    );
  }
}
