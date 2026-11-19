import 'dart:async';
import 'dart:io';
import 'package:appwrite/appwrite.dart' hide Permission;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/di/injector.dart';
import '../../../core/env/app_env.dart';
import '../../../core/moderation/ai_filtering_label.dart';
import '../../../core/presence/presence_service.dart';
import '../../../core/presence/presence_status.dart';
import '../../../core/push/message_sounds.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../../../core/widgets/tap_bounce.dart';
import 'package:share_plus/share_plus.dart';

import '../../commerce/presentation/send_coins_sheet.dart';
import '../../live/data/live_repository.dart';
import '../../live/presentation/gift_picker_sheet.dart';
import '../../live/presentation/live_providers.dart';
import '../../profile/data/blocked_users_provider.dart';
import '../../profile/data/profile_repository.dart';
import '../../support/presentation/user_report_modal.dart';
import '../../wallet/presentation/wallet_screen.dart';
import '../data/chat_repository.dart';
import 'chat_avatar_navigation.dart';
import 'chat_voice_controller.dart';
import 'gif_picker_sheet.dart';
import 'active_chat_registry.dart';
import 'chat_providers.dart';

class ChatThreadScreen extends ConsumerStatefulWidget {
  final String otherAuthId;
  final String otherDisplayName;
  final String? initialDraft;
  const ChatThreadScreen({
    super.key,
    required this.otherAuthId,
    required this.otherDisplayName,
    this.initialDraft,
  });

  @override
  ConsumerState<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends ConsumerState<ChatThreadScreen>
    with TickerProviderStateMixin {
  ChatThread? _thread;
  final List<ChatMessage> _messages = [];
  bool _loading = true;
  String? _error;
  RealtimeSubscription? _sub;
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;
  String? _myId;
  bool _iAmReseller = false;
  bool _otherIsReseller = false;
  DateTime? _otherLastActive;
  String? _otherPresenceStatus;
  Timer? _presenceRefresh;
  RealtimeSubscription? _presenceSub;

  // Gift burst and picker state
  _GiftBurst? _burst;
  late final AnimationController _burstAnim;
  bool _giftPickerOpen = false;
  List<LiveGift> _gifts = [];

  // Voice recording state
  bool _isRecording = false;
  bool _recordingCancelled = false;
  bool _willCancelOnRelease = false;
  int _recordDurationSeconds = 0;
  Timer? _recordTimer;
  double _dragOffset = 0.0;
  Offset _startPointerPos = Offset.zero;
  DateTime _pointerDownTime = DateTime.now();
  late final AnimationController _recordPulseController;

  // Real voice recording & playback controller
  late final ChatVoiceController _voiceController;

  String? get _playingVoiceId => _voiceController.playingMessageId;
  int get _playingProgressMs => _voiceController.playingPositionMs;
  int get _playingDurationMs => _voiceController.playingDurationMs;

  @override
  void initState() {
    super.initState();
    _voiceController = ChatVoiceController(
      onPlaybackChanged: () {
        if (mounted) setState(() {});
      },
    );
    _burstAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _recordPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _input.addListener(_onInputChange);
    _init();
  }

  void _onInputChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _burstAnim.dispose();
    _recordPulseController.dispose();
    _recordTimer?.cancel();
    unawaited(_voiceController.dispose());
    _input.removeListener(_onInputChange);
    _presenceRefresh?.cancel();
    _presenceSub?.close();
    final tid = _thread?.id;
    if (tid != null) ActiveChatRegistry.leave(tid);
    _sub?.close();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      try {
        final catalog = await ref.read(liveRepositoryProvider).catalog();
        if (catalog.isNotEmpty) {
          _gifts = catalog;
        }
      } catch (_) {}
      try {
        final me = await sl<AppwriteService>().account.get();
        _myId = me.$id;
      } catch (_) {
        _myId = 'my_auth_id';
      }
      try {
        final profile = await sl<ProfileRepository>().loadMyProfile();
        _iAmReseller =
            (profile?.data['resellerStatus'] as String?) == 'approved';
      } catch (_) {}
      try {
        final other = await sl<ProfileRepository>().profileFor(widget.otherAuthId);
        _otherIsReseller =
            (other?.data['resellerStatus'] as String?) == 'approved';
      } catch (_) {}
      final draft = widget.initialDraft?.trim() ?? '';
      if (draft.isNotEmpty && _input.text.isEmpty) {
        _input.text = draft;
      }
      ChatRepository.registerChatPeer(
        authId: widget.otherAuthId,
        displayName: widget.otherDisplayName,
      );
      final t = await ref
          .read(chatRepositoryProvider)
          .openThreadWith(
            widget.otherAuthId,
            displayName: widget.otherDisplayName,
          );
      final msgs = await ref.read(chatRepositoryProvider).loadMessages(t.id);
      if (!mounted) return;
      setState(() {
        _thread = t;
        _messages
          ..clear()
          ..addAll(msgs);
        _loading = false;
      });
      ActiveChatRegistry.enter(t.id);
      try {
        _subscribe(t.id);
        unawaited(_watchPresence());
      } catch (_) {}
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _prettifyError(e);
        _loading = false;
      });
    }
  }

  Future<void> _watchPresence() async {
    await _refreshPresence();
    _presenceRefresh?.cancel();
    _presenceRefresh = Timer.periodic(Duration(seconds: 30), (_) {
      _refreshPresence();
    });
    try {
      final docId =
          await sl<ProfileRepository>().profileDocIdFor(widget.otherAuthId);
      if (docId == null || !mounted) return;
      _presenceSub = sl<AppwriteService>().realtime.subscribe([
        'databases.${AppEnv.databaseId}.collections.${AppEnv.usersCollection}.documents.$docId',
      ]);
      _presenceSub!.stream.listen((event) {
        final raw = event.payload['lastActiveAt'] as String?;
        final parsed = raw == null ? null : DateTime.tryParse(raw)?.toUtc();
        final status = event.payload['presenceStatus'] as String?;
        if (!mounted) return;
        setState(() {
          _otherLastActive = parsed;
          if (status != null) _otherPresenceStatus = status;
        });
      });
    } catch (_) {}
  }

  Future<void> _refreshPresence() async {
    try {
      final p = await sl<ProfileRepository>().presenceFor(widget.otherAuthId);
      if (!mounted) return;
      setState(() {
        _otherLastActive = p.lastActiveAt;
        _otherPresenceStatus = p.presenceStatus;
      });
    } catch (_) {}
  }

  String _prettifyError(Object e) {
    final s = e.toString();
    if (s.contains('user_unauthorized')) {
      return 'You don\'t have permission to open this chat yet. Try again.';
    }
    if (s.contains('SocketException') || s.contains('Failed host lookup')) {
      return 'You\'re offline. Reconnect and try again.';
    }
    return s.replaceFirst('Exception: ', '');
  }

  void _subscribe(String threadId) {
    _sub = sl<AppwriteService>().realtime.subscribe([
      'databases.${AppEnv.databaseId}.collections.${AppEnv.chatMessagesCollection}.documents',
    ]);
    _sub!.stream.listen((event) {
      final isCreate = event.events.any((e) => e.endsWith('.create'));
      final isUpdate = event.events.any((e) => e.endsWith('.update'));
      final isDelete = event.events.any((e) => e.endsWith('.delete'));
      if (!isCreate && !isUpdate && !isDelete) return;

      final payload = event.payload;
      if (payload['threadId'] != threadId) return;

      if (isDelete) {
        final deletedId = payload['\$id'] as String?;
        final wasMine = deletedId != null &&
            _messages.any(
              (m) =>
                  (m.id == deletedId || m.id.startsWith('local_')) &&
                  m.senderId == _myId,
            );
        setState(() {
          _messages.removeWhere(
            (m) =>
                m.id == deletedId ||
                (m.id.startsWith('local_') && m.senderId == _myId),
          );
        });
        if (wasMine && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Message could not be delivered.')),
          );
        }
        return;
      }

      final msg = ChatMessage(
        id: payload['\$id'] as String,
        threadId: payload['threadId'] as String,
        senderId: payload['senderId'] as String,
        receiverId: payload['receiverId'] as String,
        text: payload['text'] as String?,
        mediaFileId: payload['mediaFileId'] as String?,
        chargeStatus: payload['chargeStatus'] as String?,
        createdAt:
            DateTime.tryParse(payload['\$createdAt'] as String? ?? '') ??
                DateTime.now(),
      );

      setState(() {
        // 1. Real doc already in the list (created path already added it) —
        //    just replace to reflect updates.
        final byId = _messages.indexWhere((m) => m.id == msg.id);
        if (byId >= 0) {
          _messages[byId] = msg;
          return;
        }

        // 2. If this is one of my own messages that we optimistically added
        //    with a `local_*` id, swap that placeholder for the real doc
        //    instead of appending a duplicate.
        if (msg.senderId == _myId) {
          final tempIdx = _messages.indexWhere((m) =>
              m.id.startsWith('local_') && m.senderId == _myId);
          if (tempIdx >= 0) {
            _messages[tempIdx] = msg;
            return;
          }
        }

        // 3. Genuinely new message — hide the other person's text until
        //    Gemini has settled (pending) so a blocked line isn't flashed.
        if (msg.senderId != _myId && msg.chargeStatus == 'pending') {
          return;
        }
        _messages.add(msg);
        final settled =
            msg.chargeStatus == 'charged' || msg.chargeStatus == 'free';
        if ((isCreate || isUpdate) &&
            msg.senderId != _myId &&
            settled &&
            !msg.isSafetyNotice) {
          MessageSounds.tick();
          if (msg.text != null && msg.text!.startsWith('[Gift]')) {
            final parts = msg.text!.substring(6).trim().split('|');
            final emoji = parts.isNotEmpty ? parts[0] : '';
            final name = parts.length > 1 ? parts[1] : 'Gift';
            _showBurst(emoji, name, widget.otherDisplayName);
          }
        }
      });
      _scrollToBottom();
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _thread == null || _sending) return;
    _input.clear();
    await _sendMessageText(text);
  }

  Future<void> _sendMessageText(
    String text, {
    String? voiceFilePath,
    int? voiceDurationSec,
  }) async {
    if (text.isEmpty || _thread == null) return;
    final repo = ref.read(chatRepositoryProvider);

    setState(() => _sending = true);
    final tempId = 'local_${DateTime.now().microsecondsSinceEpoch}';
    setState(() {
      _messages.add(ChatMessage(
        id: tempId,
        threadId: _thread!.id,
        senderId: _myId ?? '',
        receiverId: _thread!.otherAuthId,
        text: text,
        mediaFileId: voiceFilePath,
        createdAt: DateTime.now(),
        chargeStatus: 'pending',
      ));
    });
    _scrollToBottom();

    try {
      ChatMessage sent;
      if (voiceFilePath != null && voiceFilePath.isNotEmpty) {
        try {
          sent = await repo.sendVoiceMessage(
            thread: _thread!,
            filePath: voiceFilePath,
            durationSec: voiceDurationSec ?? 1,
          );
        } on UnimplementedError {
          sent = await repo.sendMessage(
            thread: _thread!,
            text: text,
            mediaFileId: voiceFilePath,
          );
        }
        _voiceController.cacheLocalPath(sent.id, voiceFilePath);
      } else {
        sent = await repo.sendMessage(thread: _thread!, text: text);
      }
      if (!mounted) return;
      setState(() {
        final tempIdx = _messages.indexWhere((m) => m.id == tempId);
        final realIdx = _messages.indexWhere((m) => m.id == sent.id);
        if (realIdx >= 0) {
          if (tempIdx >= 0) _messages.removeAt(tempIdx);
          _messages[realIdx] = sent;
        } else if (tempIdx >= 0) {
          _messages[tempIdx] = sent;
        } else {
          _messages.add(sent);
        }
      });
      _scrollToBottom();

      if (ChatRepository.useMockChatData) {
        Future.delayed(const Duration(milliseconds: 1200), () {
          if (!mounted) return;
          List<String> replies;
          if (text.startsWith('[Gift]')) {
            replies = [
              'OMG thank you so much for the gift! 🥰💖',
              'Aww you are so sweet! Thank you! 🎁✨',
              'Wow! Thank you so much! You made my day! 💕',
            ];
          } else if (text.startsWith('[Voice]')) {
            replies = [
              'Aww loved hearing your voice! 🥰',
              'So nice to hear you! How has your day been? ✨',
              'Great voice note! Talk soon! 🎧',
            ];
          } else if (text.startsWith('[Photo]')) {
            replies = [
              'Loved the photo! 📸✨',
              'Amazing picture! 😍',
              'Nice shot! Thanks for sharing! 💖',
              'Great photo! 🥰',
            ];
          } else if (text.startsWith('[GIF]')) {
            replies = [
              'Haha love this GIF! 😂✨',
              'Awesome GIF! 🎉',
              'Haha so funny! 💖',
              'Love it! 🥰',
            ];
          } else {
            replies = [
              'Sounds great! 😊',
              'Got it, thanks for telling me!',
              'Nice! Looking forward to it ✨',
              'See you on AmoraLiv!',
              'Haha totally agree! 👍',
            ];
          }
          final replyText = replies[DateTime.now().second % replies.length];
          ref.read(chatRepositoryProvider).receiveMockMessage(
                threadId: _thread!.id,
                senderId: _thread!.otherAuthId,
                text: replyText,
              );
          setState(() {
            _messages.add(ChatMessage(
              id: 'reply_${DateTime.now().microsecondsSinceEpoch}',
              threadId: _thread!.id,
              senderId: _thread!.otherAuthId,
              receiverId: _myId ?? 'my_auth_id',
              text: replyText,
              createdAt: DateTime.now(),
              chargeStatus: 'free',
            ));
          });
          _scrollToBottom();
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _messages.removeWhere((m) => m.id == tempId));
      if (!text.startsWith('[Gift]') && !text.startsWith('[Voice]') && !text.startsWith('[Photo]') && !text.startsWith('[GIF]')) {
        _input.text = text;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_prettifyError(e))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  void _sendSayHi() {
    _input.text = '👋 Hey!';
    _send();
  }

  void _sendQuickPrompt(String prompt) {
    _input.text = prompt;
    _send();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: PopScope(
        canPop: !_giftPickerOpen,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _giftPickerOpen) {
            setState(() => _giftPickerOpen = false);
          }
        },
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Stack(
            children: [
              Column(
                children: [
                  // Rose header extending through status bar
                  Container(
                    color: const Color(0xFFFA22CC),
                    child: SafeArea(
                      bottom: false,
                      child: _header(),
                    ),
                  ),
                  Expanded(
                    child: _loading
                        ? const AmoraLivChatThreadShimmer()
                        : _error != null
                            ? _errorState()
                            : _messages.isEmpty
                                ? _emptyState()
                                : _messageList(),
                  ),
                  if (_otherIsReseller && !_iAmReseller) _resellerHint(),
                  _composer(),
                ],
              ),
              if (_burst != null) _giftOverlay(),
              if (_giftPickerOpen)
                Positioned.fill(
                  child: GiftPickerPanel(
                    gifts: _gifts,
                    onPick: _sendGift,
                    onClose: () => setState(() => _giftPickerOpen = false),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Top Header / AppBar (Rose Color) ─────────────────────────────────────

  void _onHeaderAvatarTap() {
    openChatUserLiveOrProfile(
      context,
      authId: widget.otherAuthId,
      displayName: widget.otherDisplayName,
      avatarUrl: ChatRepository.avatarForMock(widget.otherAuthId),
      assetAvatar: ChatRepository.assetAvatarFor(widget.otherAuthId),
      isLive: _isOtherLive,
    );
  }

  // ─── Chat More Options Bottom Sheet (Consistent with ProfileViewScreen & LiveCreatorProfileSheet) ───

  Widget _buildTopDragPill() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      alignment: Alignment.center,
      color: Colors.transparent,
      child: Container(
        width: 38,
        height: 4,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  // ─── Chat More Options Bottom Sheet (Consistent with ProfileViewScreen & LiveCreatorProfileSheet) ───

  void _openChatOptionsSheet() {
    const dangerColor = Color(0xFFFF4D4F);
    final handle = widget.otherDisplayName.toLowerCase().replaceAll(' ', '_');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: const Color(0xFF000000),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTopDragPill(),
            const SizedBox(height: 8),

            // Centered user handle / display name matching reference
            Center(
              child: Text(
                widget.otherDisplayName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                  letterSpacing: 0.2,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Thin divider separating header from menus
            Divider(
              color: Colors.white.withValues(alpha: 0.12),
              height: 1,
              thickness: 1,
            ),

            const SizedBox(height: 8),

            // 1. Share profile
            _buildMoreMenuItem(
              icon: const Icon(
                Icons.share_outlined,
                color: Colors.white,
                size: 26,
              ),
              title: 'Share profile',
              textColor: Colors.white,
              onTap: () {
                Navigator.of(ctx).pop();
                _shareProfile();
              },
            ),

            // 2. Delete chat
            _buildMoreMenuItem(
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: dangerColor,
                size: 26,
              ),
              title: 'Delete chat',
              textColor: dangerColor,
              onTap: () {
                Navigator.of(ctx).pop();
                _showDeleteChatConfirmationSheet(context);
              },
            ),

            // 3. Report user
            _buildMoreMenuItem(
              icon: const Icon(
                Icons.flag_outlined,
                color: dangerColor,
                size: 26,
              ),
              title: 'Report user',
              textColor: dangerColor,
              onTap: () {
                Navigator.of(ctx).pop();
                _showReportSheet(context, widget.otherDisplayName, handle);
              },
            ),

            // 4. Block
            _buildMoreMenuItem(
              icon: const Icon(
                Icons.block_rounded,
                color: dangerColor,
                size: 26,
              ),
              title: 'Block',
              textColor: dangerColor,
              onTap: () {
                Navigator.of(ctx).pop();
                _showBlockConfirmationSheet(context, widget.otherDisplayName, handle);
              },
            ),

            const SizedBox(height: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildMoreMenuItem({
    required Widget icon,
    required String title,
    required VoidCallback onTap,
    Color textColor = Colors.white,
  }) {
    return TapBounce(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.centerLeft,
              child: icon,
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: textColor,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Block Confirmation Bottom Sheet (Consistent with ProfileViewScreen) ───

  void _showBlockConfirmationSheet(
    BuildContext context,
    String displayName,
    String handle,
  ) {
    final hostKey = widget.otherAuthId;
    final rawAvatar = ChatRepository.assetAvatarFor(widget.otherAuthId);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: const Color(0xFF000000),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTopDragPill(),
              const SizedBox(height: 14),
              Text(
                'Block $displayName',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 10),
              Text(
                "Blocked user won't be able to message you, find your profile or see your content.",
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 13.5,
                  height: 1.4,
                  fontFamily: 'Roboto',
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 26),
              _buildBlockBullet(
                icon: Icons.block_rounded,
                text: "You can no longer access blocked user's content.",
              ),
              const SizedBox(height: 16),
              _buildBlockBullet(
                icon: Icons.settings_outlined,
                text: 'You can unblock user at any time.',
              ),
              const SizedBox(height: 16),
              _buildBlockBullet(
                icon: Icons.person_add_disabled_outlined,
                text: 'All new or future accounts by user will be blocked.',
              ),
              const SizedBox(height: 32),
              TapBounce(
                onTap: () {
                  ref.read(blockedUsersProvider.notifier).blockUser(
                    BlockedUser(
                      id: hostKey,
                      displayName: displayName,
                      handle: handle,
                      avatarAsset: rawAvatar != null && rawAvatar.isNotEmpty ? rawAvatar : null,
                      blockedAt: DateTime.now(),
                    ),
                  );

                  Navigator.of(ctx).pop();
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$displayName has been blocked.'),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: context.isDark
                          ? const Color(0xFF121212)
                          : const Color(0xFF161524),
                    ),
                  );
                },
                child: Container(
                  height: 50,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFA22CC),
                        Color(0xFF936CE0),
                        Color(0xFF34ACEA),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFA22CC).withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Block',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TapBounce(
                onTap: () => Navigator.of(ctx).pop(),
                child: Container(
                  height: 50,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBlockBullet({required IconData icon, required String text}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.white.withValues(alpha: 0.85), size: 20),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 14,
              fontFamily: 'Roboto',
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  // ─── Report Bottom Sheet (Consistent with ProfileViewScreen) ───

  void _showReportSheet(
    BuildContext context,
    String targetName, [
    String? handle,
  ]) {
    final hostKey = widget.otherAuthId;
    final rawAvatar = ChatRepository.assetAvatarFor(widget.otherAuthId);
    final userHandle = handle ??
        (widget.otherDisplayName.startsWith('@')
            ? widget.otherDisplayName
            : '@${widget.otherDisplayName.toLowerCase().replaceAll(' ', '')}');

    UserReportModal.show(
      context,
      targetUserId: hostKey,
      displayName: targetName,
      handle: userHandle,
      avatarUrl: (rawAvatar != null && rawAvatar.isNotEmpty) ? rawAvatar : null,
      onBlocked: () {
        if (mounted) {
          Navigator.of(context).maybePop();
        }
      },
    );
  }

  // ─── Delete Chat Confirmation Bottom Sheet ───

  void _showDeleteChatConfirmationSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: context.isDark
          ? const Color(0xFF121212)
          : const Color(0xFF161524),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTopDragPill(),
              const SizedBox(height: 14),
              const Text(
                'Delete Chat?',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 10),
              Text(
                'Are you sure you want to delete all messages in this conversation? This action cannot be undone.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 13.5,
                  height: 1.4,
                  fontFamily: 'Roboto',
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              TapBounce(
                onTap: () {
                  Navigator.of(ctx).pop();
                  _deleteChat();
                },
                child: Container(
                  height: 50,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF4D4F),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: const Text(
                    'Delete Chat',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TapBounce(
                onTap: () => Navigator.of(ctx).pop(),
                child: Container(
                  height: 50,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _deleteChat() {
    setState(() {
      _messages.clear();
    });
    final tid = _thread?.id;
    if (tid != null) {
      ChatRepository.clearMessagesForThread(tid);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Chat messages deleted.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: context.isDark
            ? const Color(0xFF121212)
            : const Color(0xFF161524),
      ),
    );
  }

  Future<void> _shareProfile() async {
    final shareText =
        'Check out ${widget.otherDisplayName}\'s profile on AmoraLiv: https://amoraliv.app/user/${widget.otherAuthId}';
    try {
      await SharePlus.instance.share(ShareParams(text: shareText));
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: shareText));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Profile link copied to clipboard!'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: context.isDark
                ? const Color(0xFF121212)
                : const Color(0xFF161524),
          ),
        );
      }
    }
  }

  Widget _header() {
    return Container(
      height: 56,
      padding: EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: Color(0xFFFA22CC),
      ),
      child: Row(
        children: [
          // Back button (< chevron)
          IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 20,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),

          // User Avatar with subtle white border & green dot only if online
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _onHeaderAvatarTap,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  padding: EdgeInsets.all(_isOtherLive ? 2.0 : 0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: _isOtherLive
                        ? const LinearGradient(
                            colors: [
                              Color(0xFFFA22CC),
                              Color(0xFF936CE0),
                              Color(0xFF34ACEA),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    border: _isOtherLive
                        ? null
                        : Border.all(
                            color: Colors.white.withValues(alpha: 0.8),
                            width: 1.5,
                          ),
                  ),
                  child: _isOtherLive
                      ? Container(
                          padding: const EdgeInsets.all(1.5),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFA22CC),
                            shape: BoxShape.circle,
                          ),
                          child: _avatarWidget(size: 33),
                        )
                      : _avatarWidget(size: 36),
                ),
                if (_isOtherOnline)
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: const Color(0xFF00E676),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFFA22CC),
                          width: 1.8,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Name + dropdown arrow + "Active now"
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TapBounce(
                  onTap: _openChatOptionsSheet,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          widget.otherDisplayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 1),
                Builder(
                  builder: (_) {
                    final isOnline = _isOtherOnline;
                    final label = isOnline
                        ? 'Active now'
                        : PresenceService.statusLabel(
                            _otherLastActive,
                            presenceStatus: _otherPresenceStatus,
                          );
                    return Text(
                      label.isEmpty ? (isOnline ? 'Active now' : 'Offline') : label,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          // Reseller send coins action
          if (_iAmReseller)
            IconButton(
              tooltip: 'Send coins',
              icon: Icon(LucideIcons.coins),
              color: Colors.white,
              onPressed: () => openSendCoinsSheet(
                context,
                toUserId: widget.otherAuthId,
                toName: widget.otherDisplayName,
              ),
            ),

          // Call icon (opens Premium Match Call modal)
          IconButton(
            tooltip: 'Call',
            icon: const Icon(
              Icons.phone_rounded,
              color: Colors.white,
              size: 21,
            ),
            onPressed: _openCallOptionModal,
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    final vox = context.amoraliv;
    final isDark = context.isDark;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Large circular profile picture
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark ? vox.border : const Color(0xFFEEEEEE),
                  width: 1.5,
                ),
              ),
              child: _avatarWidget(size: 86),
            ),
            const SizedBox(height: 14),

            // Name
            Text(
              widget.otherDisplayName,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                fontSize: 22,
                fontWeight: FontWeight.w500,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 18),

            // Large waving hand emoji
            const Text(
              '👋',
              style: TextStyle(fontSize: 54),
            ),
            const SizedBox(height: 16),

            // Stadium outline button: "Tap to say hi!"
            TapBounce(
              onTap: _sendSayHi,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isDark ? vox.border : const Color(0xFFD1D1D6),
                    width: 1.2,
                  ),
                  color: isDark ? vox.card : Colors.white,
                ),
                child: Text(
                  'Tap to say hi!',
                  style: TextStyle(
                    color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Quick Prompt Chips directly above composer ───────────────────────────

  Widget _quickSuggestions() {
    final vox = context.amoraliv;
    final isDark = context.isDark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: TapBounce(
              onTap: () => _sendQuickPrompt('Hey! How are you?'),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isDark ? vox.border : const Color(0xFFD1D1D6),
                    width: 1.2,
                  ),
                  color: isDark ? vox.card : Colors.white,
                ),
                child: Text(
                  'Hey! How are you?',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TapBounce(
              onTap: () => _sendQuickPrompt('What are you up to?'),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isDark ? vox.border : const Color(0xFFD1D1D6),
                    width: 1.2,
                  ),
                  color: isDark ? vox.card : Colors.white,
                ),
                child: Text(
                  'What are you up to?',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Message List ─────────────────────────────────────────────────────────

  Widget _messageList() {
    final vox = context.amoraliv;
    final isDark = context.isDark;

    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      itemCount: _messages.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          // Top greeting card
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Column(
              children: [
                _avatarWidget(size: 80),
                const SizedBox(height: 10),
                Text(
                  widget.otherDisplayName,
                  style: TextStyle(
                    color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'AmoraLiv Community Chat',
                  style: TextStyle(
                    color: isDark ? vox.muted : const Color(0xFF8E8E93),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          );
        }

        final m = _messages[i - 1];
        final mine = m.senderId == _myId;
        final filtering =
            mine && m.chargeStatus == 'pending' && !m.isSafetyNotice;
        final prev = i > 1 ? _messages[i - 2] : null;
        final showTimestamp = prev == null ||
            m.createdAt.difference(prev.createdAt).inMinutes >= 5;
        return Column(
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (showTimestamp)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Center(
                  child: Text(
                    _timeLabel(m.createdAt),
                    style: TextStyle(
                      color: isDark ? vox.muted : const Color(0xFF8E8E93),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            _bubble(m, mine),
            if (filtering) AiFilteringLabel(onDark: mine),
          ],
        );
      },
    );
  }

  Widget _bubble(ChatMessage m, bool mine) {
    final vox = context.amoraliv;
    final isDark = context.isDark;

    if (m.isSafetyNotice) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0x1AF59E0B),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x4DF59E0B)),
          ),
          child: Text(
            (m.text ?? '').replaceFirst('[AmoraLiv Safety] ', ''),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isDark ? vox.ink : const Color(0xFF1E1E1E),
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    if (m.text != null && m.text!.startsWith('[Gift]')) {
      return _giftBubble(m, mine, vox, isDark);
    }

    if (m.text != null && m.text!.startsWith('[Voice]')) {
      return _voiceBubble(m, mine, vox, isDark);
    }

    if ((m.text != null && m.text!.startsWith('[Photo]')) ||
        (m.mediaFileId != null && m.mediaFileId!.isNotEmpty)) {
      return _photoBubble(m, mine, vox, isDark);
    }

    if (m.text != null && m.text!.startsWith('[GIF]')) {
      return _gifBubble(m, mine, vox, isDark);
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.75,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: mine
            ? (isDark ? const Color(0xFF1E1E1E) : const Color(0xFF1E1E1E))
            : (isDark ? vox.card : const Color(0xFFF0F1F5)),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(20),
          topRight: const Radius.circular(20),
          bottomLeft: Radius.circular(mine ? 20 : 4),
          bottomRight: Radius.circular(mine ? 4 : 20),
        ),
        border: isDark && !mine
            ? Border.all(color: vox.border, width: 1.0)
            : null,
      ),
      child: Text(
        m.text ?? '📎 media',
        style: TextStyle(
          color: mine ? Colors.white : (isDark ? vox.ink : const Color(0xFF1E1E1E)),
          fontSize: 15,
          height: 1.35,
        ),
      ),
    );
  }

  Widget _giftBubble(ChatMessage m, bool mine, AmoraLivColors vox, bool isDark) {
    final raw = m.text!.substring(6).trim();
    final parts = raw.split('|');
    final emoji = parts.isNotEmpty ? parts[0] : '';
    final name = parts.length > 1 ? parts[1] : 'Gift';
    final coins = parts.length > 2 ? (int.tryParse(parts[2]) ?? 0) : 0;

    return TapBounce(
      onTap: () {
        _showBurst(emoji, name, mine ? 'You' : widget.otherDisplayName);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.74,
        ),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: mine
              ? (isDark ? const Color(0xFF1C1C1C) : const Color(0xFF1E1E1E))
              : (isDark ? vox.card : const Color(0xFFF0F1F5)),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(mine ? 20 : 4),
            bottomRight: Radius.circular(mine ? 4 : 20),
          ),
          border: Border.all(
            color: AppColors.brandPrimary.withValues(alpha: 0.35),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.brandPrimary.withValues(alpha: 0.10),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: emoji.startsWith('http')
                      ? Image.network(
                          emoji,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            CupertinoIcons.gift_fill,
                            color: Colors.amber,
                            size: 32,
                          ),
                        )
                      : const Icon(
                          CupertinoIcons.gift_fill,
                          color: Colors.amber,
                          size: 32,
                        ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: mine ? Colors.white : (isDark ? vox.ink : const Color(0xFF1E1E1E)),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      mine ? 'You sent a gift' : '${widget.otherDisplayName} sent a gift',
                      style: TextStyle(
                        fontSize: 11,
                        color: mine ? Colors.white70 : (isDark ? vox.muted : const Color(0xFF8E8E93)),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: AppColors.brandPrimary.withValues(alpha: 0.18),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (coins > 0) ...[
                            const Icon(Icons.monetization_on, color: Colors.amber, size: 11),
                            const SizedBox(width: 3),
                          ],
                          Text(
                            coins == 0 ? 'Free Gift' : '$coins coins',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.brandPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _timeLabel(m.createdAt),
              style: TextStyle(
                fontSize: 10,
                color: mine ? Colors.white54 : (isDark ? vox.muted : const Color(0xFF8E8E93)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _voiceBubble(ChatMessage m, bool mine, AmoraLivColors vox, bool isDark) {
    final raw = m.text!.substring(7).trim();
    int duration = int.tryParse(raw) ?? 3;
    if (duration <= 0) duration = 3;

    final isPlaying = _playingVoiceId == m.id;
    final effectiveTotalMs = isPlaying && _playingDurationMs > 0
        ? _playingDurationMs
        : duration * 1000;
    final effectiveDurationSec = (effectiveTotalMs / 1000).ceil().clamp(1, 3600);
    final progressFraction = isPlaying && effectiveTotalMs > 0
        ? (_playingProgressMs / effectiveTotalMs).clamp(0.0, 1.0)
        : 0.0;

    final remainingSec = isPlaying
        ? ((effectiveTotalMs - _playingProgressMs) / 1000)
            .ceil()
            .clamp(0, effectiveDurationSec)
        : duration;

    final durationStr = '0:${remainingSec.toString().padLeft(2, '0')}';

    final waveformHeights = [
      6.0, 11.0, 16.0, 9.0, 14.0, 20.0, 12.0, 8.0, 15.0, 22.0, 
      18.0, 10.0, 13.0, 17.0, 8.0, 14.0, 19.0, 9.0, 15.0, 7.0
    ];

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.74,
      ),
      padding: const EdgeInsets.fromLTRB(10, 10, 14, 8),
      decoration: BoxDecoration(
        color: mine
            ? (isDark ? const Color(0xFF1C1C1C) : const Color(0xFF1E1E1E))
            : (isDark ? vox.card : const Color(0xFFF0F1F5)),
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(20),
          topRight: const Radius.circular(20),
          bottomLeft: Radius.circular(mine ? 20 : 4),
          bottomRight: Radius.circular(mine ? 4 : 20),
        ),
        border: Border.all(
          color: mine
              ? AppColors.brandPrimary.withValues(alpha: 0.3)
              : (isDark ? vox.border : Colors.transparent),
          width: 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TapBounce(
                onTap: () => _togglePlayVoice(m, duration),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.brandPrimary,
                  ),
                  child: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 24,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: List.generate(waveformHeights.length, (index) {
                          final barProgress = (index + 1) / waveformHeights.length;
                          final active = progressFraction >= barProgress;
                          return Container(
                            width: 3,
                            height: waveformHeights[index],
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.brandPrimary
                                  : (mine
                                      ? Colors.white38
                                      : (isDark ? vox.muted : const Color(0xFFB0B0B8))),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          durationStr,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: mine ? Colors.white70 : (isDark ? vox.muted : const Color(0xFF8E8E93)),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.mic,
                              size: 11,
                              color: mine ? Colors.white54 : (isDark ? vox.muted : const Color(0xFF8E8E93)),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              'Voice note',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: mine ? Colors.white54 : (isDark ? vox.muted : const Color(0xFF8E8E93)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            _timeLabel(m.createdAt),
            style: TextStyle(
              fontSize: 9.5,
              color: mine ? Colors.white38 : (isDark ? vox.muted : const Color(0xFF8E8E93)),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _togglePlayVoice(ChatMessage m, int durationSec) async {
    final result = await _voiceController.togglePlay(
      messageId: m.id,
      mediaSource: m.mediaFileId,
      fallbackDurationSec: durationSec,
    );
    if (!mounted) return;
    if (result == VoicePlayResult.noAudioFile) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Audio unavailable for this voice note'),
          duration: Duration(milliseconds: 1500),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (result == VoicePlayResult.unavailable) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Audio playback unavailable. Please rebuild and restart the app.'),
          duration: Duration(milliseconds: 1800),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (result == VoicePlayResult.error) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not play voice note'),
          duration: Duration(milliseconds: 1500),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  String _timeLabel(DateTime t) {
    final now = DateTime.now();
    final same = t.year == now.year && t.month == now.month && t.day == now.day;
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return same ? '$hh:$mm' : '${t.day}/${t.month} $hh:$mm';
  }

  Widget _photoBubble(ChatMessage m, bool mine, AmoraLivColors vox, bool isDark) {
    String? source;
    if (m.text != null && m.text!.startsWith('[Photo]')) {
      source = m.text!.substring(7).trim();
    }
    if ((source == null || source.isEmpty) && m.mediaFileId != null && m.mediaFileId!.isNotEmpty) {
      source = m.mediaFileId;
    }

    final hasSource = source != null && source.isNotEmpty;
    final isLocal = hasSource && File(source).existsSync();
    final isHttp = hasSource && (source.startsWith('http://') || source.startsWith('https://'));

    Widget imageWidget;
    if (!hasSource) {
      imageWidget = Container(
        height: 180,
        color: isDark ? const Color(0xFF121212) : const Color(0xFFE5E7EB),
        child: const Center(
          child: Icon(Icons.broken_image_rounded, color: Colors.grey, size: 36),
        ),
      );
    } else if (isLocal) {
      imageWidget = Image.file(
        File(source),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          height: 180,
          color: isDark ? const Color(0xFF121212) : const Color(0xFFE5E7EB),
          child: const Center(
            child: Icon(Icons.broken_image_rounded, color: Colors.grey, size: 36),
          ),
        ),
      );
    } else if (isHttp) {
      imageWidget = CachedNetworkImage(
        imageUrl: source,
        fit: BoxFit.cover,
        placeholder: (_, _) => Container(
          height: 180,
          color: isDark ? const Color(0xFF121212) : const Color(0xFFE5E7EB),
          child: const Center(
            child: CupertinoActivityIndicator(),
          ),
        ),
        errorWidget: (_, _, _) => Container(
          height: 180,
          color: isDark ? const Color(0xFF121212) : const Color(0xFFE5E7EB),
          child: const Center(
            child: Icon(Icons.broken_image_rounded, color: Colors.grey, size: 36),
          ),
        ),
      );
    } else {
      final url = sl<AppwriteService>().filePreview(
        AppEnv.chatMediaBucket,
        source,
        width: 600,
        quality: 80,
      );
      imageWidget = CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (_, _) => Container(
          height: 180,
          color: isDark ? const Color(0xFF121212) : const Color(0xFFE5E7EB),
          child: const Center(
            child: CupertinoActivityIndicator(),
          ),
        ),
        errorWidget: (_, _, _) => Container(
          height: 180,
          color: isDark ? const Color(0xFF121212) : const Color(0xFFE5E7EB),
          child: const Center(
            child: Icon(Icons.broken_image_rounded, color: Colors.grey, size: 36),
          ),
        ),
      );
    }

    final bubbleRadius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(mine ? 18 : 4),
      bottomRight: Radius.circular(mine ? 4 : 18),
    );

    return TapBounce(
      onTap: hasSource ? () => _openFullPhoto(source!) : null,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
          maxHeight: 280,
        ),
        decoration: BoxDecoration(
          borderRadius: bubbleRadius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: bubbleRadius,
          child: Stack(
            children: [
              imageWidget,
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 36,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.55),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 6,
                right: 8,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _timeLabel(m.createdAt),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        shadows: [
                          Shadow(
                            blurRadius: 3,
                            color: Colors.black87,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                    if (mine) ...[
                      const SizedBox(width: 4),
                      Icon(
                        m.chargeStatus == 'pending'
                            ? Icons.access_time_rounded
                            : Icons.done_all_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openFullPhoto(String photoSource) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _FullScreenPhotoViewer(source: photoSource),
      ),
    );
  }

  Widget _gifBubble(ChatMessage m, bool mine, AmoraLivColors vox, bool isDark) {
    final gifUrl = m.text != null && m.text!.startsWith('[GIF]')
        ? m.text!.substring(5).trim()
        : (m.text ?? '');
    final bubbleRadius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(mine ? 18 : 4),
      bottomRight: Radius.circular(mine ? 4 : 18),
    );

    return TapBounce(
      onTap: gifUrl.isNotEmpty ? () => _openFullPhoto(gifUrl) : null,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
          maxHeight: 280,
        ),
        decoration: BoxDecoration(
          borderRadius: bubbleRadius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: bubbleRadius,
          child: Stack(
            children: [
              CachedNetworkImage(
                imageUrl: gifUrl,
                fit: BoxFit.cover,
                placeholder: (_, _) => Container(
                  height: 180,
                  color: isDark ? const Color(0xFF121212) : const Color(0xFFE5E7EB),
                  child: const Center(
                    child: CupertinoActivityIndicator(),
                  ),
                ),
                errorWidget: (_, _, _) => Container(
                  height: 180,
                  color: isDark ? const Color(0xFF121212) : const Color(0xFFE5E7EB),
                  child: const Center(
                    child: Icon(Icons.broken_image_rounded, color: Colors.grey, size: 36),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 36,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.55),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 6,
                right: 8,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _timeLabel(m.createdAt),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w500,
                        shadows: [
                          Shadow(
                            blurRadius: 3,
                            color: Colors.black87,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                    if (mine) ...[
                      const SizedBox(width: 4),
                      Icon(
                        m.chargeStatus == 'pending'
                            ? Icons.access_time_rounded
                            : Icons.done_all_rounded,
                        size: 13,
                        color: Colors.white,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _resellerHint() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      color: AppColors.brandAccent.withValues(alpha: 0.08),
      child: const Text(
        'This person sells coins. Agree a price here, then they send coins from their stock.',
        style: TextStyle(color: Color(0xFF8E8E93), fontSize: 12, height: 1.35),
      ),
    );
  }

  Widget _errorState() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(LucideIcons.triangleAlert,
              color: AppColors.brandPink, size: 44),
          const SizedBox(height: 12),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.amoraliv.subtle,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: () {
              setState(() {
                _loading = true;
                _error = null;
              });
              _init();
            },
            icon: const Icon(LucideIcons.rotateCcw, size: 16),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // ─── Bottom Composer matching reference image in light mode ───────────────

  // ─── Bottom Composer with continuous pointer voice recording ───────────────

  Widget _composer() {
    final vox = context.amoraliv;
    final isDark = context.isDark;

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Quick suggestion chips shown when chat is empty
          if (_messages.isEmpty) _quickSuggestions(),

          Container(
            padding: const EdgeInsets.fromLTRB(6, 8, 8, 10),
            decoration: BoxDecoration(
              color: isDark ? Colors.black : Colors.white,
              border: Border(
                top: BorderSide(
                  color: isDark ? vox.border : const Color(0xFFF0F0F2),
                  width: 1,
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Left & center section: Either text composer or active recording bar
                Expanded(
                  child: _isRecording
                      ? _recordingActiveBar(vox, isDark)
                      : _textInputBar(vox, isDark),
                ),

                const SizedBox(width: 4),

                // Right action: Send button (if text), or Mic + Gift buttons
                if (!_isRecording && _input.text.trim().isNotEmpty)
                  IconButton(
                    icon: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFFA22CC),
                      ),
                      child: const Icon(
                        Icons.arrow_upward_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    onPressed: _send,
                  )
                else ...[
                  // Voice Mic button with continuous pointer tracking
                  Listener(
                    key: const ValueKey('voice_mic_listener'),
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: _onPointerDown,
                    onPointerMove: _onPointerMove,
                    onPointerUp: _onPointerUp,
                    onPointerCancel: _onPointerCancel,
                    child: AnimatedBuilder(
                      animation: _recordPulseController,
                      builder: (_, _) {
                        if (_isRecording) {
                          return Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _willCancelOnRelease
                                  ? Colors.redAccent
                                  : const Color(0xFFFA22CC),
                              boxShadow: [
                                BoxShadow(
                                  color: (_willCancelOnRelease
                                          ? Colors.redAccent
                                          : const Color(0xFFFA22CC))
                                      .withValues(alpha: 0.45),
                                  blurRadius:
                                      10 + (_recordPulseController.value * 6),
                                  spreadRadius:
                                      1 + (_recordPulseController.value * 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              _willCancelOnRelease
                                  ? Icons.delete_outline_rounded
                                  : Icons.mic,
                              color: Colors.white,
                              size: 24,
                            ),
                          );
                        }
                        return Container(
                          padding: const EdgeInsets.all(8),
                          child: Icon(
                            Icons.mic_none_rounded,
                            color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                            size: 24,
                          ),
                        );
                      },
                    ),
                  ),

                  // Gift icon when not recording; exact width placeholder when recording to keep Mic button perfectly anchored
                  if (!_isRecording)
                    IconButton(
                      icon: Icon(
                        CupertinoIcons.gift_fill,
                        color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                        size: 22,
                      ),
                      onPressed: _openGifts,
                    )
                  else
                    const SizedBox(width: 48),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _recordingActiveBar(AmoraLivColors vox, bool isDark) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: isDark ? vox.inputFill : const Color(0xFFF2F3F7),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          // Cancel [X] button for instant tap-cancel
          InkWell(
            onTap: () => _cancelVoiceRecording(showFeedback: true),
            borderRadius: BorderRadius.circular(99),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                Icons.close_rounded,
                color: isDark ? vox.muted : const Color(0xFF8E8E93),
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 4),

          // Pulsing red recording dot
          AnimatedBuilder(
            animation: _recordPulseController,
            builder: (_, _) => Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.redAccent.withValues(
                  alpha: 0.4 + (_recordPulseController.value * 0.6),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.redAccent.withValues(
                      alpha: 0.4 * _recordPulseController.value,
                    ),
                    blurRadius: 6,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Live Timer
          Text(
            '0:${_recordDurationSeconds.toString().padLeft(2, '0')}',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              fontFamily: 'Roboto',
              color: isDark ? vox.ink : const Color(0xFF1E1E1E),
            ),
          ),
          const SizedBox(width: 8),

          // Mini oscillating wave bars
          AnimatedBuilder(
            animation: _recordPulseController,
            builder: (_, _) {
              final v = _recordPulseController.value;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _miniWaveBar(6 + (v * 8), isDark, vox),
                  const SizedBox(width: 2.5),
                  _miniWaveBar(14 - (v * 7), isDark, vox),
                  const SizedBox(width: 2.5),
                  _miniWaveBar(8 + (v * 10), isDark, vox),
                  const SizedBox(width: 2.5),
                  _miniWaveBar(15 - (v * 9), isDark, vox),
                ],
              );
            },
          ),

          const Spacer(),

          // Slide to cancel / Release to cancel indicator
          Transform.translate(
            offset: Offset(_dragOffset.clamp(-40.0, 0.0), 0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _willCancelOnRelease
                      ? Icons.delete_outline_rounded
                      : Icons.chevron_left_rounded,
                  color: _willCancelOnRelease
                      ? Colors.redAccent
                      : const Color(0xFF8E8E93),
                  size: 18,
                ),
                const SizedBox(width: 2),
                Text(
                  _willCancelOnRelease
                      ? 'Release to cancel'
                      : 'Slide to cancel',
                  style: TextStyle(
                    color: _willCancelOnRelease
                        ? Colors.redAccent
                        : const Color(0xFF8E8E93),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _textInputBar(AmoraLivColors vox, bool isDark) {
    return Row(
      children: [
        // Plus button [+]
        IconButton(
          icon: Icon(
            Icons.add_rounded,
            color: isDark ? vox.ink : const Color(0xFF1E1E1E),
            size: 28,
          ),
          onPressed: _onPlusPressed,
        ),

        // Capsule text field
        Expanded(
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: isDark ? vox.inputFill : const Color(0xFFF2F3F7),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 5,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    cursorColor: const Color(0xFFFA22CC),
                    style: TextStyle(
                      color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                      fontSize: 15,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Message',
                      hintStyle: TextStyle(
                        color: isDark ? vox.muted : const Color(0xFF8E8E93),
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      filled: false,
                      fillColor: Colors.transparent,
                      isDense: true,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // GIF pill
                TapBounce(
                  onTap: _openGifPicker,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isDark ? vox.muted : const Color(0xFF8E8E93),
                        width: 1.2,
                      ),
                    ),
                    child: Text(
                      'GIF',
                      style: TextStyle(
                        color: isDark ? vox.muted : const Color(0xFF757575),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _miniWaveBar(double height, bool isDark, AmoraLivColors vox) {
    return Container(
      width: 2.5,
      height: height.clamp(4.0, 20.0),
      decoration: BoxDecoration(
        color: const Color(0xFFFA22CC),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  // ─── Voice Recording Handlers (Pointer-based for 100% reliable slide & release) ───

  void _onPointerDown(PointerDownEvent event) {
    _startPointerPos = event.position;
    _pointerDownTime = DateTime.now();
    _recordingCancelled = false;
    _willCancelOnRelease = false;
    _dragOffset = 0.0;
    _recordDurationSeconds = 0;

    HapticFeedback.heavyImpact();
    _recordTimer?.cancel();
    _recordPulseController.repeat(reverse: true);

    setState(() {
      _isRecording = true;
    });

    unawaited(_beginAudioCapture());

    _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || !_isRecording) {
        timer.cancel();
        return;
      }
      setState(() {
        _recordDurationSeconds++;
      });
    });
  }

  Future<void> _beginAudioCapture() async {
    final result = await _voiceController.startRecording();
    if (!mounted || !_isRecording) return;
    if (result == VoiceStartResult.permissionDenied) {
      _cancelVoiceRecording(showFeedback: false);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Microphone permission is required to record voice notes'),
          duration: Duration(milliseconds: 2000),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (result == VoiceStartResult.permissionRequestedInterrupted) {
      _cancelVoiceRecording(showFeedback: false);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Microphone enabled — hold to record'),
          duration: Duration(milliseconds: 1600),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (result == VoiceStartResult.unavailable) {
      _cancelVoiceRecording(showFeedback: false);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Voice recording unavailable. Please rebuild and restart the app.'),
          duration: Duration(milliseconds: 2200),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _finishAndSendVoiceRecording(int duration) async {
    final recordedPath = await _voiceController.stopRecording();
    if (!mounted) return;
    if (recordedPath != null && recordedPath.isNotEmpty) {
      await _sendMessageText(
        '[Voice] $duration',
        voiceFilePath: recordedPath,
        voiceDurationSec: duration,
      );
    } else if (_voiceController.lastStartResult == VoiceStartResult.unavailable) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Voice recording unavailable. Please rebuild and restart the app.'),
          duration: Duration(milliseconds: 2200),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else if (_voiceController.lastStartResult != VoiceStartResult.permissionDenied &&
        _voiceController.lastStartResult != VoiceStartResult.permissionRequestedInterrupted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not record voice note. Please hold longer and try again.'),
          duration: Duration(milliseconds: 1800),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_isRecording || _recordingCancelled) return;
    final dx = event.position.dx - _startPointerPos.dx;
    final shouldCancel = dx < -60;
    if (shouldCancel != _willCancelOnRelease) {
      HapticFeedback.mediumImpact();
    }
    setState(() {
      _dragOffset = dx.clamp(-140.0, 0.0);
      _willCancelOnRelease = shouldCancel;
    });
  }

  Future<void> _onPointerUp(PointerUpEvent event) async {
    if (!_isRecording) return;
    _recordTimer?.cancel();
    _recordPulseController.stop();

    final heldMs = DateTime.now().difference(_pointerDownTime).inMilliseconds;
    final recordedSec = _recordDurationSeconds;
    final isShortTap = heldMs < 400 && recordedSec == 0;
    final duration = recordedSec > 0
        ? recordedSec
        : (heldMs / 1000).ceil().clamp(1, 60);
    final wasCancelled = _willCancelOnRelease || _recordingCancelled;

    setState(() {
      _isRecording = false;
      _willCancelOnRelease = false;
      _recordingCancelled = false;
      _recordDurationSeconds = 0;
      _dragOffset = 0.0;
    });

    if (wasCancelled) {
      unawaited(_voiceController.cancelRecording());
      HapticFeedback.mediumImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.delete_outline_rounded, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('Recording cancelled'),
              ],
            ),
            duration: Duration(milliseconds: 1000),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    if (isShortTap) {
      unawaited(_voiceController.cancelRecording());
      // Short tap - show hint
      HapticFeedback.selectionClick();
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.mic, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('Hold to record, release to send'),
              ],
            ),
            duration: Duration(milliseconds: 1400),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    // Finished recording! Send voice note
    HapticFeedback.mediumImpact();
    await _finishAndSendVoiceRecording(duration);
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (!_isRecording) return;
    if (_willCancelOnRelease) {
      _cancelVoiceRecording(showFeedback: true);
    } else {
      final heldMs = DateTime.now().difference(_pointerDownTime).inMilliseconds;
      if (heldMs >= 500) {
        final duration = _recordDurationSeconds > 0
            ? _recordDurationSeconds
            : (heldMs / 1000).ceil().clamp(1, 60);
        _recordTimer?.cancel();
        _recordPulseController.stop();
        setState(() {
          _isRecording = false;
          _willCancelOnRelease = false;
          _recordingCancelled = false;
          _recordDurationSeconds = 0;
          _dragOffset = 0.0;
        });
        unawaited(_finishAndSendVoiceRecording(duration));
      } else {
        _cancelVoiceRecording();
      }
    }
  }

  void _cancelVoiceRecording({bool showFeedback = false}) {
    _recordTimer?.cancel();
    _recordPulseController.stop();
    unawaited(_voiceController.cancelRecording());
    setState(() {
      _isRecording = false;
      _willCancelOnRelease = false;
      _recordingCancelled = false;
      _recordDurationSeconds = 0;
      _dragOffset = 0.0;
    });
    if (showFeedback && mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.delete_outline_rounded, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text('Recording cancelled'),
            ],
          ),
          duration: Duration(milliseconds: 1000),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ─── Gallery / Photo Picker Actions ────────────────────────────────────────

  Future<void> _onPlusPressed() async {
    if (_sending) return;

    bool granted = false;
    try {
      if (Platform.isAndroid) {
        final androidInfo = await DeviceInfoPlugin().androidInfo;
        if (androidInfo.version.sdkInt >= 33) {
          var status = await Permission.photos.status;
          if (!status.isGranted && !status.isLimited) {
            status = await Permission.photos.request();
          }
          granted = status.isGranted || status.isLimited;
          if (!granted && status.isPermanentlyDenied) {
            _showPermissionSettingsDialog();
            return;
          }
        } else {
          var status = await Permission.storage.status;
          if (!status.isGranted) {
            status = await Permission.storage.request();
          }
          granted = status.isGranted;
          if (!granted && status.isPermanentlyDenied) {
            _showPermissionSettingsDialog();
            return;
          }
        }
      } else if (Platform.isIOS) {
        var status = await Permission.photos.status;
        if (!status.isGranted && !status.isLimited) {
          status = await Permission.photos.request();
        }
        granted = status.isGranted || status.isLimited;
        if (!granted && status.isPermanentlyDenied) {
          _showPermissionSettingsDialog();
          return;
        }
      } else {
        granted = true;
      }
    } catch (_) {
      // Fallback
      final status = await Permission.photos.request();
      granted = status.isGranted || status.isLimited;
    }

    if (!granted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gallery permission is required to send photos.'),
        ),
      );
      return;
    }

    await _pickAndSendPhoto();
  }

  void _showPermissionSettingsDialog() {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Gallery Permission Required'),
        content: const Text(
          'AmoraLiv needs access to your gallery to send photos in chat. Please enable it in Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndSendPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (picked == null) return;
      if (!mounted) return;

      await _sendPhoto(picked.path);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open gallery. Please try again.')),
      );
    }
  }

  Future<void> _sendPhoto(String imagePath) async {
    if (imagePath.isEmpty || _thread == null) return;
    final repo = ref.read(chatRepositoryProvider);

    setState(() => _sending = true);
    final tempId = 'local_${DateTime.now().microsecondsSinceEpoch}';
    final photoPayload = '[Photo] $imagePath';
    setState(() {
      _messages.add(ChatMessage(
        id: tempId,
        threadId: _thread!.id,
        senderId: _myId ?? '',
        receiverId: _thread!.otherAuthId,
        text: photoPayload,
        mediaFileId: imagePath,
        createdAt: DateTime.now(),
        chargeStatus: 'pending',
      ));
    });
    _scrollToBottom();

    try {
      final sent = await repo.sendPhotoMessage(
        thread: _thread!,
        filePath: imagePath,
      );
      if (!mounted) return;
      setState(() {
        final tempIdx = _messages.indexWhere((m) => m.id == tempId);
        final realIdx = _messages.indexWhere((m) => m.id == sent.id);
        if (realIdx >= 0) {
          if (tempIdx >= 0) _messages.removeAt(tempIdx);
          _messages[realIdx] = sent;
        } else if (tempIdx >= 0) {
          _messages[tempIdx] = sent;
        } else {
          _messages.add(sent);
        }
      });
      _scrollToBottom();

      if (ChatRepository.useMockChatData) {
        Future.delayed(const Duration(milliseconds: 1200), () {
          if (!mounted) return;
          final replies = [
            'Loved the photo! 📸✨',
            'Amazing picture! 😍',
            'Nice shot! Thanks for sharing! 💖',
            'Great photo! 🥰',
          ];
          final replyText = replies[DateTime.now().second % replies.length];
          ref.read(chatRepositoryProvider).receiveMockMessage(
                threadId: _thread!.id,
                senderId: _thread!.otherAuthId,
                text: replyText,
              );
          setState(() {
            _messages.add(ChatMessage(
              id: 'reply_${DateTime.now().microsecondsSinceEpoch}',
              threadId: _thread!.id,
              senderId: _thread!.otherAuthId,
              receiverId: _myId ?? 'my_auth_id',
              text: replyText,
              createdAt: DateTime.now(),
              chargeStatus: 'free',
            ));
          });
          _scrollToBottom();
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _messages.removeWhere((m) => m.id == tempId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_prettifyError(e))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _openGifPicker() {
    FocusScope.of(context).unfocus();
    showGifPickerSheet(
      context,
      onSelectGif: (gifUrl) {
        _sendGif(gifUrl);
      },
    );
  }

  Future<void> _sendGif(String gifUrl) async {
    if (gifUrl.isEmpty || _thread == null) return;
    final repo = ref.read(chatRepositoryProvider);

    setState(() => _sending = true);
    final tempId = 'local_${DateTime.now().microsecondsSinceEpoch}';
    final payload = '[GIF] $gifUrl';
    setState(() {
      _messages.add(ChatMessage(
        id: tempId,
        threadId: _thread!.id,
        senderId: _myId ?? '',
        receiverId: _thread!.otherAuthId,
        text: payload,
        createdAt: DateTime.now(),
        chargeStatus: 'pending',
      ));
    });
    _scrollToBottom();

    try {
      final sent = await repo.sendMessage(
        thread: _thread!,
        text: payload,
      );
      if (!mounted) return;
      setState(() {
        final tempIdx = _messages.indexWhere((m) => m.id == tempId);
        final realIdx = _messages.indexWhere((m) => m.id == sent.id);
        if (realIdx >= 0) {
          if (tempIdx >= 0) _messages.removeAt(tempIdx);
          _messages[realIdx] = sent;
        } else if (tempIdx >= 0) {
          _messages[tempIdx] = sent;
        } else {
          _messages.add(sent);
        }
      });
      _scrollToBottom();

      if (ChatRepository.useMockChatData) {
        Future.delayed(const Duration(milliseconds: 1200), () {
          if (!mounted) return;
          final replies = [
            'Haha love this GIF! 😂✨',
            'Awesome GIF! 🎉',
            'Haha so funny! 💖',
            'Love it! 🥰',
          ];
          final replyText = replies[DateTime.now().second % replies.length];
          ref.read(chatRepositoryProvider).receiveMockMessage(
                threadId: _thread!.id,
                senderId: _thread!.otherAuthId,
                text: replyText,
              );
          setState(() {
            _messages.add(ChatMessage(
              id: 'reply_${DateTime.now().microsecondsSinceEpoch}',
              threadId: _thread!.id,
              senderId: _thread!.otherAuthId,
              receiverId: _myId ?? 'my_auth_id',
              text: replyText,
              createdAt: DateTime.now(),
              chargeStatus: 'free',
            ));
          });
          _scrollToBottom();
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _messages.removeWhere((m) => m.id == tempId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_prettifyError(e))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ─── Call Option Modal (Matching reference image) ─────────────────────────

  void _openCallOptionModal() {
    final vox = context.amoraliv;
    final isDark = context.isDark;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? vox.card : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (modalCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top drag pill handle
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? vox.border : const Color(0xFFE5E5EA),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                // Premium Match Call tile (matching reference image)
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    Navigator.of(modalCtx).pop();
                    openWalletScreen(context, ref);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 12),
                    child: Row(
                      children: [
                        // Video camera with heart badge icon
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              Icons.videocam_outlined,
                              size: 28,
                              color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                            ),
                            Positioned(
                              left: -2,
                              bottom: -2,
                              child: Container(
                                padding: const EdgeInsets.all(1),
                                decoration: BoxDecoration(
                                  color: isDark ? vox.card : Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.favorite_border_rounded,
                                  size: 13,
                                  color: isDark
                                      ? vox.ink
                                      : const Color(0xFF1E1E1E),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),

                        // Title
                        Expanded(
                          child: Text(
                            'Premium Match Call',
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 16.5,
                              fontWeight: FontWeight.w500,
                              color: isDark ? vox.ink : const Color(0xFF1E1E1E),
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),

                        // Gold star coin icon and rate "300/min"
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFFFD54F),
                                    Color(0xFFFFB300)
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.star_rounded,
                                  size: 15,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              '300/min',
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color:
                                    isDark ? vox.ink : const Color(0xFF1E1E1E),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── Gift Handlers & Overlay (Same as Live Screen) ─────────────────────────

  void _openGifts() {
    FocusScope.of(context).unfocus();
    setState(() => _giftPickerOpen = true);
  }

  Future<void> _sendGift(LiveGift gift) async {
    setState(() => _giftPickerOpen = false);
    _showBurst(gift.emoji, gift.name, 'You');
    HapticFeedback.mediumImpact();
    final text = '[Gift] ${gift.emoji}|${gift.name}|${gift.coinCost}';
    await _sendMessageText(text);
  }

  void _showBurst(String emoji, String name, String from) {
    if (!mounted) return;
    _burstAnim.reset();
    setState(() => _burst = _GiftBurst(emoji, name, from));
    _burstAnim.forward().whenComplete(() {
      if (mounted) setState(() => _burst = null);
    });
  }

  Widget _giftOverlay() {
    final burst = _burst;
    if (burst == null) return const SizedBox.shrink();
    return Positioned.fill(
      child: IgnorePointer(
        child: FadeTransition(
          opacity: Tween<double>(
            begin: 1,
            end: 0,
          ).animate(CurvedAnimation(parent: _burstAnim, curve: Curves.easeOut)),
          child: Center(
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.6, end: 1.25).animate(
                CurvedAnimation(parent: _burstAnim, curve: Curves.easeOutBack),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.35),
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (burst.emoji.startsWith('http'))
                      Image.network(
                        burst.emoji,
                        width: 100,
                        height: 100,
                        fit: BoxFit.contain,
                        errorBuilder: (c, e, s) => const Icon(
                          CupertinoIcons.gift_fill,
                          color: Colors.amber,
                          size: 70,
                        ),
                      )
                    else
                      const Icon(CupertinoIcons.gift_fill, color: Colors.amber, size: 70),
                    const SizedBox(height: 10),
                    Text(
                      '${burst.from} sent ${burst.name}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'Roboto',
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool get _isOtherLive => ChatRepository.isUserLive(widget.otherAuthId);

  bool get _isOtherOnline {
    if (ChatRepository.isUserOnline(widget.otherAuthId)) return true;
    final kind = PresenceService.kindFor(
      presenceStatus: _otherPresenceStatus,
      lastActiveAt: _otherLastActive,
    );
    return kind == PresenceKind.online;
  }

  // ─── Avatar Helper ────────────────────────────────────────────────────────

  Widget _avatarWidget({required double size}) {
    final assetAvatar = ChatRepository.assetAvatarFor(widget.otherAuthId);
    if (assetAvatar != null && assetAvatar.isNotEmpty) {
      return ClipOval(
        child: Image.asset(
          assetAvatar,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _gradientAvatar(widget.otherDisplayName, size),
        ),
      );
    }
    if (widget.otherAuthId == 'creator_alice') {
      return ClipOval(
        child: Image.asset(
          'assets/images/creator_alice.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }
    if (widget.otherAuthId == 'creator_bob') {
      return ClipOval(
        child: Image.asset(
          'assets/images/creator_bob.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    }
    final avatarUrl = ChatRepository.avatarForMock(widget.otherAuthId);
    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: avatarUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, _) => _gradientAvatar(widget.otherDisplayName, size),
          errorWidget: (_, _, _) =>
              _gradientAvatar(widget.otherDisplayName, size),
        ),
      );
    }
    return _gradientAvatar(widget.otherDisplayName, size);
  }

  Widget _gradientAvatar(String name, double size) {
    final initial =
        name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            AppColors.brandPink,
            AppColors.brandIndigo,
            AppColors.brandCyan,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.38,
        ),
      ),
    );
  }
}

class _GiftBurst {
  final String emoji;
  final String name;
  final String from;
  _GiftBurst(this.emoji, this.name, this.from);
}

class _FullScreenPhotoViewer extends StatelessWidget {
  final String source;
  const _FullScreenPhotoViewer({required this.source});

  @override
  Widget build(BuildContext context) {
    final isLocal = File(source).existsSync();
    final isHttp = source.startsWith('http://') || source.startsWith('https://');

    Widget child;
    if (isLocal) {
      child = Image.file(File(source), fit: BoxFit.contain);
    } else if (isHttp) {
      child = CachedNetworkImage(
        imageUrl: source,
        fit: BoxFit.contain,
        placeholder: (_, _) => const Center(
          child: CupertinoActivityIndicator(color: Colors.white),
        ),
        errorWidget: (_, _, _) => const Center(
          child: Icon(Icons.broken_image_rounded, color: Colors.white70, size: 48),
        ),
      );
    } else {
      final url = sl<AppwriteService>().fileView(
        AppEnv.chatMediaBucket,
        source,
      );
      child = CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.contain,
        placeholder: (_, _) => const Center(
          child: CupertinoActivityIndicator(color: Colors.white),
        ),
        errorWidget: (_, _, _) => const Center(
          child: Icon(Icons.broken_image_rounded, color: Colors.white70, size: 48),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Photo',
          style: TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4.0,
          child: child,
        ),
      ),
    );
  }
}
