import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/presence/presence_status.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/presence_avatar.dart';
import '../data/chat_repository.dart';
import 'chat_thread_screen.dart';
import 'not_a_follower_dialog.dart';

class ChatRequestItem {
  final String authId;
  final String name;
  final String messagePreview;
  final String? avatarUrl;
  final String? assetAvatar;
  final bool isOnline;

  const ChatRequestItem({
    required this.authId,
    required this.name,
    required this.messagePreview,
    this.avatarUrl,
    this.assetAvatar,
    this.isOnline = true,
  });
}

class ChatRequestsScreen extends ConsumerStatefulWidget {
  const ChatRequestsScreen({super.key});

  @override
  ConsumerState<ChatRequestsScreen> createState() => _ChatRequestsScreenState();
}

class _ChatRequestsScreenState extends ConsumerState<ChatRequestsScreen> {
  // Mock users matching uploaded reference Image 1
  static final List<ChatRequestItem> _horizontalUsers = [
    ChatRequestItem(
      authId: 'mock_frank',
      name: 'Frank',
      messagePreview: 'Hi there!',
      avatarUrl: ChatRepository.avatarForMock('mock_frank'),
      isOnline: true,
    ),
    ChatRequestItem(
      authId: 'mock_grace',
      name: 'Grace',
      messagePreview: 'How are you?',
      avatarUrl: ChatRepository.avatarForMock('mock_grace'),
      isOnline: true,
    ),
    ChatRequestItem(
      authId: 'mock_hank',
      name: 'Hank',
      messagePreview: "Let's chat!",
      avatarUrl: ChatRepository.avatarForMock('mock_hank'),
      isOnline: true,
    ),
    ChatRequestItem(
      authId: 'mock_ivy',
      name: 'Ivy',
      messagePreview: 'Good morning!',
      avatarUrl: ChatRepository.avatarForMock('mock_ivy'),
      isOnline: true,
    ),
    ChatRequestItem(
      authId: 'mock_jack',
      name: 'Jack',
      messagePreview: 'See you soon.',
      avatarUrl: ChatRepository.avatarForMock('mock_jack'),
      isOnline: true,
    ),
  ];

  static final List<ChatRequestItem> _requestsList = [
    ChatRequestItem(
      authId: 'mock_frank',
      name: 'Frank',
      messagePreview: 'Hi there!',
      avatarUrl: ChatRepository.avatarForMock('mock_frank'),
      isOnline: true,
    ),
    ChatRequestItem(
      authId: 'mock_grace',
      name: 'Grace',
      messagePreview: 'How are you?',
      avatarUrl: ChatRepository.avatarForMock('mock_grace'),
      isOnline: true,
    ),
    ChatRequestItem(
      authId: 'mock_hank',
      name: 'Hank',
      messagePreview: "Let's chat!",
      avatarUrl: ChatRepository.avatarForMock('mock_hank'),
      isOnline: true,
    ),
  ];

  void _onChatSelected(ChatRequestItem item) {
    showNotAFollowerDialog(
      context,
      name: item.name,
      onContinue: () {
        ChatRepository.registerChatPeer(
          authId: item.authId,
          displayName: item.name,
          avatarUrl: item.avatarUrl,
          assetAvatar: item.assetAvatar,
          isOnline: item.isOnline,
        );
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatThreadScreen(
              otherAuthId: item.authId,
              otherDisplayName: item.name,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final vox = context.amoraliv;
    final bgColor = isDark ? const Color(0xFF000000) : Colors.white;
    final inkColor = isDark ? Colors.white : vox.ink;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: inkColor,
            size: 24,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Chat Requests',
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: inkColor,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),

              // ── Top Horizontal Avatars Row ──────────────────────────────
              SizedBox(
                height: 96,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: _horizontalUsers.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (context, i) {
                    final user = _horizontalUsers[i];
                    return GestureDetector(
                      onTap: () => _onChatSelected(user),
                      behavior: HitTestBehavior.opaque,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PresenceAvatar(
                            size: 58,
                            displayName: user.name,
                            imageUrl: user.avatarUrl,
                            presence: user.isOnline
                                ? PresenceKind.online
                                : PresenceKind.offline,
                            showDot: user.isOnline,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            user.name,
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: inkColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 20),

              // ── "Requests" Section Header ───────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'Requests',
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: inkColor,
                    letterSpacing: -0.3,
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // ── Requests List ───────────────────────────────────────────
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _requestsList.length,
                itemBuilder: (context, i) {
                  final item = _requestsList[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () => _onChatSelected(item),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 8),
                        child: Row(
                          children: [
                            PresenceAvatar(
                              size: 50,
                              displayName: item.name,
                              imageUrl: item.avatarUrl,
                              presence: item.isOnline
                                  ? PresenceKind.online
                                  : PresenceKind.offline,
                              showDot: false,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: TextStyle(
                                      fontFamily: 'Roboto',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: inkColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.messagePreview,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: 'Roboto',
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? const Color(0xFF8E8E93)
                                          : vox.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
