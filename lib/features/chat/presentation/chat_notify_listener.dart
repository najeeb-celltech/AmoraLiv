import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';
import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/di/injector.dart';
import '../../../core/env/app_env.dart';
import '../../../core/moderation/moderation_copy.dart';
import '../../../core/push/message_sounds.dart';
import 'active_chat_registry.dart';
import 'chat_providers.dart';
import 'chat_thread_screen.dart';

/// Foreground chat alerts.
///
/// When a new message arrives while the app is open:
///  - if the user is already inside that thread → soft tick (handled in
///    [ChatThreadScreen]; this listener stays quiet)
///  - otherwise → distinct message tone + a brief top banner
///
/// Background / killed-state delivery is handled by FCM via
/// `chat-message-charge` → `fcm-send`.
class ChatNotifyListener extends ConsumerStatefulWidget {
  final Widget child;
  const ChatNotifyListener({super.key, required this.child});

  @override
  ConsumerState<ChatNotifyListener> createState() => _ChatNotifyListenerState();
}

class _ChatNotifyListenerState extends ConsumerState<ChatNotifyListener> {
  RealtimeSubscription? _sub;
  String? _myId;
  OverlayEntry? _banner;
  Timer? _bannerTimer;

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
        'databases.${AppEnv.databaseId}.collections.${AppEnv.chatMessagesCollection}.documents',
      ]);
      _sub!.stream.listen(_onEvent);
    } catch (_) {}
  }

  Future<void> _onEvent(RealtimeMessage msg) async {
    final isCreate = msg.events.any((e) => e.endsWith('.create'));
    final isUpdate = msg.events.any((e) => e.endsWith('.update'));
    if (!isCreate && !isUpdate) return;

    final payload = msg.payload;
    final receiverId = payload['receiverId'] as String?;
    final senderId = payload['senderId'] as String?;
    final threadId = payload['threadId'] as String?;
    final chargeStatus = payload['chargeStatus'] as String?;
    final text = (payload['text'] as String?)?.trim() ?? 'New message';
    if (receiverId == null || _myId == null) return;
    if (receiverId != _myId) return;
    if (senderId == _myId) return;

    // Boy messages start as pending and may be deleted for insufficient coins.
    // Only alert once the charge settled (or girls' free messages).
    final settled = chargeStatus == 'charged' || chargeStatus == 'free';
    if (!settled) return;
    if (isChatSafetyNotice(text)) return;
    // Create with free (girl) is fine; create with charged is rare. Prefer
    // update-to-charged so we don't toast on a message that gets deleted.
    if (isCreate && chargeStatus == 'charged') {
      // Charged on create shouldn't happen; ignore duplicates via update.
    }

    // Already looking at this conversation — ChatThreadScreen plays the soft
    // tick. We only alert when the user is elsewhere in the app.
    if (ActiveChatRegistry.isViewing(threadId)) return;

    await MessageSounds.message();

    String name = 'New message';
    try {
      if (senderId != null && senderId.isNotEmpty) {
        name = await ref.read(chatRepositoryProvider).displayNameFor(senderId);
      }
    } catch (_) {}

    if (!mounted) return;
    _showBanner(
      title: name,
      body: text.length > 80 ? '${text.substring(0, 80)}…' : text,
      onTap: () {
        _hideBanner();
        if (senderId == null || senderId.isEmpty) return;
        Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
          builder: (_) => ChatThreadScreen(
            otherAuthId: senderId,
            otherDisplayName: name,
          ),
        ));
      },
    );
  }

  void _showBanner({
    required String title,
    required String body,
    required VoidCallback onTap,
  }) {
    _hideBanner();
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    _banner = OverlayEntry(
      builder: (ctx) {
        final top = MediaQuery.paddingOf(ctx).top + 8;
        return Positioned(
          top: top,
          left: 12,
          right: 12,
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Color(0xFF1A1442),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: context.amoraliv.ink.withValues(alpha: 0.25),
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                        ),
                      ),
                      child: Text(
                        title.trim().isEmpty
                            ? '?'
                            : title.trim().characters.first.toUpperCase(),
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    overlay.insert(_banner!);
    _bannerTimer = Timer(Duration(seconds: 4), _hideBanner);
  }

  void _hideBanner() {
    _bannerTimer?.cancel();
    _bannerTimer = null;
    _banner?.remove();
    _banner = null;
  }

  @override
  void dispose() {
    _hideBanner();
    _sub?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
