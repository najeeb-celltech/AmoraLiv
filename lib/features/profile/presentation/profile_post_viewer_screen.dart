import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:video_player/video_player.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_icons.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../live/presentation/live_mini_player_service.dart';
import '../../social/presentation/profile_view_screen.dart';
import '../../social/data/mock_social_feed.dart';
import '../../social/data/social_repository.dart';
import '../../social/presentation/social_providers.dart';
import '../../support/presentation/user_report_modal.dart';
import '../data/blocked_users_provider.dart';
import '../data/profile_providers.dart';

/// Representation of gifts available to send on a post.
class PostGiftItem {
  final String id;
  final String name;
  final String emoji;
  final int coins;
  final Color color;

  const PostGiftItem({
    required this.id,
    required this.name,
    required this.emoji,
    required this.coins,
    required this.color,
  });
}

const List<PostGiftItem> kPostGifts = [
  PostGiftItem(
    id: 'g_star',
    name: 'Star',
    emoji:
        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Star/3D/star_3d.png',
    coins: 0,
    color: Color(0xFFFFD700),
  ),
  PostGiftItem(
    id: 'g_heart',
    name: 'Heart',
    emoji:
        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Heart%20suit/3D/heart_suit_3d.png',
    coins: 8,
    color: Color(0xFFFF2D55),
  ),
  PostGiftItem(
    id: 'g_icecream',
    name: 'Ice Cream',
    emoji:
        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Ice%20cream/3D/ice_cream_3d.png',
    coins: 39,
    color: Color(0xFFFF9500),
  ),
  PostGiftItem(
    id: 'g_strawberry',
    name: 'Strawberry',
    emoji:
        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Strawberry/3D/strawberry_3d.png',
    coins: 59,
    color: Color(0xFFFF3B30),
  ),
  PostGiftItem(
    id: 'g_party',
    name: 'Party',
    emoji:
        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Party%20popper/3D/party_popper_3d.png',
    coins: 79,
    color: Color(0xFFAF52DE),
  ),
  PostGiftItem(
    id: 'g_rose',
    name: 'Rose',
    emoji:
        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Rose/3D/rose_3d.png',
    coins: 99,
    color: Color(0xFFFF2D55),
  ),
  PostGiftItem(
    id: 'g_fire',
    name: 'Fire',
    emoji:
        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Fire/3D/fire_3d.png',
    coins: 149,
    color: Color(0xFFFF9500),
  ),
  PostGiftItem(
    id: 'g_trophy',
    name: 'Trophy',
    emoji:
        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Trophy/3D/trophy_3d.png',
    coins: 199,
    color: Color(0xFFFFCC00),
  ),
  PostGiftItem(
    id: 'g_crown',
    name: 'Crown',
    emoji:
        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Crown/3D/crown_3d.png',
    coins: 499,
    color: Color(0xFFFFD700),
  ),
  PostGiftItem(
    id: 'g_diamond',
    name: 'Diamond',
    emoji:
        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Gem%20stone/3D/gem_stone_3d.png',
    coins: 799,
    color: Color(0xFF5856D6),
  ),
  PostGiftItem(
    id: 'g_rocket',
    name: 'Rocket',
    emoji:
        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Rocket/3D/rocket_3d.png',
    coins: 999,
    color: Color(0xFF007AFF),
  ),
  PostGiftItem(
    id: 'g_ring',
    name: 'Ring',
    emoji:
        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Ring/3D/ring_3d.png',
    coins: 1499,
    color: Color(0xFFFFD700),
  ),
];

const List<PostGiftItem> _kPostGifts = kPostGifts;

class _GiftBurstData {
  final String emoji;
  final String name;
  final String to;

  _GiftBurstData({
    required this.emoji,
    required this.name,
    required this.to,
  });
}

/// Post / Moment viewer screen displaying media with top header with back nav icon,
/// actions (share, like, comment, gift, three dots) placed directly on the post itself,
/// and bottom tab with user info and follow button right after the user name using app consistent theme.
class ProfilePostViewerScreen extends ConsumerStatefulWidget {
  final FeedPost post;
  final String authorName;
  final String authorAvatar;
  final Future<FeedPost> Function(FeedPost)? onToggleLike;
  final VoidCallback? onShare;
  final VoidCallback? onSendGift;
  final bool initialFollowing;
  final VoidCallback? onToggleFollow;

  const ProfilePostViewerScreen({
    super.key,
    required this.post,
    required this.authorName,
    required this.authorAvatar,
    this.onToggleLike,
    this.onShare,
    this.onSendGift,
    this.initialFollowing = false,
    this.onToggleFollow,
  });

  @override
  ConsumerState<ProfilePostViewerScreen> createState() =>
      _ProfilePostViewerScreenState();
}

class _ProfilePostViewerScreenState
    extends ConsumerState<ProfilePostViewerScreen>
    with TickerProviderStateMixin {
  late FeedPost _currentPost;
  late bool _isLiked;
  late int _likeCount;
  bool _isFollowing = false;
  VideoPlayerController? _videoController;
  bool _videoInitialized = false;
  bool _isPlaying = true;

  // Gift burst animation
  _GiftBurstData? _burstData;
  late AnimationController _burstAnimController;

  // Double tap heart animation
  bool _showDoubleTapHeart = false;
  late AnimationController _doubleTapHeartAnimController;

  @override
  void initState() {
    super.initState();
    // Close any lingering floating mini player so it doesn't float over posts/videos
    if (LiveMiniPlayerService.instance.isShowing) {
      LiveMiniPlayerService.instance.close();
    }
    // Posts/videos are not live streams: never allow PiP / mini player here.
    LiveMiniPlayerService.instance.pushPipSuppression();
    _currentPost = widget.post;
    _isLiked = widget.post.liked;
    _likeCount = widget.post.likeCount;
    _isFollowing = widget.initialFollowing;

    _burstAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _doubleTapHeartAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );

    if (_currentPost.kind == 'video') {
      _initVideo();
    }
  }

  Future<void> _initVideo() async {
    try {
      final ctrl = VideoPlayerController.asset('assets/videos/live_demo.mp4');
      _videoController = ctrl;
      await ctrl.initialize();
      if (!mounted) return;
      await ctrl.setLooping(true);
      await ctrl.play();
      setState(() {
        _videoInitialized = true;
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    LiveMiniPlayerService.instance.popPipSuppression();
    _burstAnimController.dispose();
    _doubleTapHeartAnimController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    if (_videoController == null || !_videoInitialized) return;
    setState(() {
      if (_videoController!.value.isPlaying) {
        _videoController!.pause();
        _isPlaying = false;
      } else {
        _videoController!.play();
        _isPlaying = true;
      }
    });
  }

  // ─── 1. LIKE ACTION ────────────────────────────────────────────────────────
  Future<void> _handleLikeToggle() async {
    final before = _currentPost;
    final nextLiked = !_isLiked;
    final nextCount =
        nextLiked ? _likeCount + 1 : (_likeCount - 1).clamp(0, 1 << 30);

    setState(() {
      _isLiked = nextLiked;
      _likeCount = nextCount;
      _currentPost = _currentPost.copyWith(
        liked: nextLiked,
        likeCount: nextCount,
      );
    });

    if (widget.onToggleLike != null) {
      try {
        final updated = await widget.onToggleLike!(before);
        if (mounted) {
          setState(() {
            _currentPost = updated;
            _isLiked = updated.liked;
            _likeCount = updated.likeCount;
          });
        }
      } catch (_) {}
    }
  }

  void _onDoubleTapMedia() {
    if (!_isLiked) {
      _handleLikeToggle();
    }
    _doubleTapHeartAnimController.reset();
    setState(() => _showDoubleTapHeart = true);
    _doubleTapHeartAnimController.forward().whenComplete(() {
      if (mounted) setState(() => _showDoubleTapHeart = false);
    });
  }

  // ─── 2. SHARE ACTION ───────────────────────────────────────────────────────
  Future<void> _handleShare() async {
    if (widget.onShare != null) {
      widget.onShare!();
      return;
    }

    final author = widget.authorName.isNotEmpty
        ? widget.authorName
        : (_currentPost.authorName.isNotEmpty
            ? _currentPost.authorName
            : 'AmoraLiv creator');
    final caption = _currentPost.caption.trim().isNotEmpty
        ? ' "${_currentPost.caption.trim()}"'
        : '';
    final text =
        'Check out $author\'s post on AmoraLiv$caption: https://amoraliv.app/post/${_currentPost.id}';

    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: '$author\'s post on AmoraLiv',
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {}
  }

  // ─── 3. COMMENTS ACTION ────────────────────────────────────────────────────
  void _showCommentsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _PostCommentsBottomSheet(
          post: _currentPost,
          onCommentCountChanged: (newCount) {
            setState(() {
              _currentPost = _currentPost.copyWith(commentCount: newCount);
            });
          },
        );
      },
    );
  }

  // ─── 4. GIFT ACTION ────────────────────────────────────────────────────────
  void _showGiftSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final authorDisplayName = widget.authorName.isNotEmpty
            ? widget.authorName
            : (_currentPost.authorName.isNotEmpty
                ? _currentPost.authorName
                : 'Creator');

        return Container(
          height: MediaQuery.sizeOf(sheetContext).height * 0.48,
          decoration: const BoxDecoration(
            color: Color(0xFF141218),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(color: Colors.white12, width: 1),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            children: [
              // Drag handle
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 4),
                alignment: Alignment.center,
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 10),
                // Header
                Row(
                  children: [
                    const Icon(
                      CupertinoIcons.gift_fill,
                      color: Color(0xFFFA22CC),
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Send a Gift',
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'To $authorDisplayName',
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 14),
              // Gift grid
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification is OverscrollNotification &&
                        notification.overscroll < -6) {
                      Navigator.of(sheetContext).pop();
                      return true;
                    }
                    if (notification is ScrollUpdateNotification &&
                        notification.metrics.pixels <= 0 &&
                        (notification.scrollDelta ?? 0) < -8) {
                      Navigator.of(sheetContext).pop();
                      return true;
                    }
                    return false;
                  },
                  child: GridView.builder(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    shrinkWrap: true,
                    itemCount: _kPostGifts.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.84,
                    ),
                  itemBuilder: (_, i) {
                    final gift = _kPostGifts[i];
                    return TapBounce(
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        widget.onSendGift?.call();
                        _triggerGiftBurst(gift);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 4, horizontal: 2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (gift.emoji.startsWith('http'))
                              Image.network(
                                gift.emoji,
                                width: 42,
                                height: 42,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => Icon(
                                  CupertinoIcons.gift_fill,
                                  size: 32,
                                  color: gift.color,
                                ),
                              )
                            else
                              Icon(CupertinoIcons.gift_fill,
                                  size: 32, color: gift.color),
                            const SizedBox(height: 5),
                            Text(
                              gift.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                fontFamily: 'Roboto',
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (gift.coins > 0) ...[
                                  const AmoraCoinIcon(size: 11),
                                  const SizedBox(width: 3),
                                ],
                                Text(
                                  gift.coins == 0 ? 'Free' : '${gift.coins}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: gift.coins == 0
                                        ? const Color(0xFF34ACEA)
                                        : Colors.amber,
                                    fontFamily: 'Roboto',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
  }

  void _triggerGiftBurst(PostGiftItem gift) {
    final authorDisplayName = widget.authorName.isNotEmpty
        ? widget.authorName
        : (_currentPost.authorName.isNotEmpty
            ? _currentPost.authorName
            : 'Creator');

    _burstAnimController.reset();
    setState(() {
      _burstData = _GiftBurstData(
        emoji: gift.emoji,
        name: gift.name,
        to: authorDisplayName,
      );
    });

    _burstAnimController.forward().whenComplete(() {
      if (mounted) {
        setState(() => _burstData = null);
      }
    });
  }

  // ─── 5. MORE OPTIONS (3-DOT) — BLOCK USER & REPORT THIS CONTENT ───────────
  void _showMoreOptionsSheet() {
    const dangerColor = Color(0xFFFF4D4F);
    final displayName = widget.authorName.isNotEmpty
        ? widget.authorName
        : (_currentPost.authorName.isNotEmpty
            ? _currentPost.authorName
            : 'Creator');
    final targetUserId = _currentPost.authorId.isNotEmpty
        ? _currentPost.authorId
        : 'user_${displayName.toLowerCase().replaceAll(RegExp(r'\s+'), '_')}';
    final handle =
        '@${displayName.toLowerCase().replaceAll(RegExp(r'\s+'), '')}';
    final rawAvatar = widget.authorAvatar.isNotEmpty
        ? widget.authorAvatar
        : _currentPost.authorAvatarFileId;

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
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                displayName,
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
            Divider(
              color: Colors.white.withValues(alpha: 0.12),
              height: 1,
              thickness: 1,
            ),
            const SizedBox(height: 8),
            _buildMoreMenuItem(
              icon: const Icon(
                Icons.block_rounded,
                color: dangerColor,
                size: 26,
              ),
              title: 'Block user',
              textColor: dangerColor,
              onTap: () {
                Navigator.of(ctx).pop();
                _showBlockConfirmationSheet(
                  context,
                  targetUserId: targetUserId,
                  displayName: displayName,
                  handle: handle,
                  rawAvatar: rawAvatar,
                );
              },
            ),
            _buildMoreMenuItem(
              icon: const Icon(
                Icons.flag_outlined,
                color: dangerColor,
                size: 26,
              ),
              title: 'Report this content',
              textColor: dangerColor,
              onTap: () {
                Navigator.of(ctx).pop();
                UserReportModal.show(
                  context,
                  targetUserId: targetUserId,
                  displayName: displayName,
                  handle: handle,
                  avatarUrl: rawAvatar.isNotEmpty ? rawAvatar : null,
                  initialTarget:
                      _currentPost.kind == 'video' ? 'Video' : 'Post',
                  onBlocked: () {
                    if (mounted && Navigator.of(context).canPop()) {
                      Navigator.of(context).pop(_currentPost);
                    }
                  },
                );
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

  void _showBlockConfirmationSheet(
    BuildContext context, {
    required String targetUserId,
    required String displayName,
    required String handle,
    required String rawAvatar,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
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
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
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
                          id: targetUserId,
                          displayName: displayName,
                          handle: handle,
                          avatarAsset:
                              rawAvatar.isNotEmpty ? rawAvatar : null,
                          blockedAt: DateTime.now(),
                        ),
                      );
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$displayName has been blocked.'),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: const Color(0xFF000000),
                    ),
                  );
                  if (mounted && Navigator.of(context).canPop()) {
                    Navigator.of(context).pop(_currentPost);
                  }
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
                        color:
                            const Color(0xFFFA22CC).withValues(alpha: 0.3),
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

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return '$count';
  }

  Widget _buildMedia(String imagePath) {
    const placeholderColor = Color(0xFF121212);
    if (imagePath.startsWith('assets/')) {
      return Image.asset(
        imagePath,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          color: placeholderColor,
          child: const Center(
            child: Icon(LucideIcons.image, color: Colors.white24, size: 48),
          ),
        ),
      );
    }
    if (imagePath.startsWith('/') || imagePath.contains(r':\')) {
      try {
        if (File(imagePath).existsSync()) {
          return Image.file(
            File(imagePath),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(color: placeholderColor),
          );
        }
      } catch (_) {}
    }
    return CachedNetworkImage(
      imageUrl: imagePath,
      fit: BoxFit.cover,
      placeholder: (_, _) => Container(
        color: placeholderColor,
        child: const Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: AppColors.brandPrimary,
            ),
          ),
        ),
      ),
      errorWidget: (_, _, _) => Container(
        color: placeholderColor,
        child: const Center(
          child: Icon(LucideIcons.image, color: Colors.white24, size: 48),
        ),
      ),
    );
  }

  Widget _buildAuthorAvatar(String avatarPath) {
    final myDoc = ref.watch(myProfileProvider);
    final myAuthId = (myDoc?.data['authId'] as String?)?.trim() ?? '';
    final isOwnPost = _currentPost.authorId == 'me' ||
        (myAuthId.isNotEmpty && _currentPost.authorId == myAuthId);

    String trimmed = avatarPath.trim();
    if (trimmed.isEmpty && isOwnPost) {
      final myRawAvatar = (myDoc?.data['avatarFileId'] as String?)?.trim() ?? '';
      trimmed = myRawAvatar.isNotEmpty
          ? myRawAvatar
          : 'assets/images/koala_profile_cover.jpg';
    }

    Widget fallbackWidget() {
      if (isOwnPost) {
        return Image.asset(
          'assets/images/koala_profile_cover.jpg',
          width: 40,
          height: 40,
          fit: BoxFit.cover,
        );
      }
      return Container(
        width: 40,
        height: 40,
        color: Colors.white.withValues(alpha: 0.15),
        alignment: Alignment.center,
        child: const Icon(LucideIcons.user, color: Colors.white70, size: 20),
      );
    }

    Widget avatarContent;
    if (trimmed == 'koala' ||
        trimmed == 'assets/images/koala_profile_cover.jpg') {
      avatarContent = Image.asset(
        'assets/images/koala_profile_cover.jpg',
        width: 40,
        height: 40,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallbackWidget(),
      );
    } else if (trimmed.startsWith('assets/')) {
      avatarContent = Image.asset(
        trimmed,
        width: 40,
        height: 40,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallbackWidget(),
      );
    } else if (trimmed.startsWith('http://') ||
        trimmed.startsWith('https://')) {
      avatarContent = CachedNetworkImage(
        imageUrl: trimmed,
        width: 40,
        height: 40,
        fit: BoxFit.cover,
        placeholder: (_, _) => fallbackWidget(),
        errorWidget: (_, _, _) => fallbackWidget(),
      );
    } else if (trimmed.startsWith('/') || trimmed.contains(r':\')) {
      bool exists = false;
      try {
        exists = File(trimmed).existsSync();
      } catch (_) {}
      avatarContent = exists
          ? Image.file(
              File(trimmed),
              width: 40,
              height: 40,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallbackWidget(),
            )
          : fallbackWidget();
    } else if (trimmed.isNotEmpty) {
      String resolvedUrl = '';
      try {
        resolvedUrl = ref.read(socialRepositoryProvider).avatarUrl(trimmed);
      } catch (_) {}
      avatarContent = resolvedUrl.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: resolvedUrl,
              width: 40,
              height: 40,
              fit: BoxFit.cover,
              placeholder: (_, _) => fallbackWidget(),
              errorWidget: (_, _, _) => fallbackWidget(),
            )
          : fallbackWidget();
    } else {
      avatarContent = fallbackWidget();
    }

    return SizedBox(
      width: 40,
      height: 40,
      child: ClipOval(child: avatarContent),
    );
  }

  Widget _buildOverlayAction({
    IconData? icon,
    Widget? iconWidget,
    required String label,
    Color iconColor = Colors.white,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (iconWidget != null)
            iconWidget
          else if (icon != null)
            Icon(
              icon,
              color: iconColor,
              size: 28,
              shadows: const [
                Shadow(blurRadius: 6, color: Colors.black87),
              ],
            ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFamily: 'Roboto',
              shadows: [
                Shadow(blurRadius: 4, color: Colors.black87),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGiftBurstOverlay() {
    if (_burstData == null) return const SizedBox.shrink();
    final burst = _burstData!;
    return IgnorePointer(
      child: Center(
        child: FadeTransition(
          opacity: Tween<double>(begin: 1.0, end: 0.0).animate(
            CurvedAnimation(
              parent: _burstAnimController,
              curve: const Interval(0.65, 1.0, curve: Curves.easeOut),
            ),
          ),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.5, end: 1.15).animate(
              CurvedAnimation(
                parent: _burstAnimController,
                curve: const Interval(0.0, 0.45, curve: Curves.elasticOut),
              ),
            ),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFA22CC).withValues(alpha: 0.35),
                    blurRadius: 28,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (burst.emoji.startsWith('http'))
                    Image.network(
                      burst.emoji,
                      width: 80,
                      height: 80,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Icon(
                        CupertinoIcons.gift_fill,
                        color: Colors.amber,
                        size: 60,
                      ),
                    )
                  else
                    const Icon(
                      CupertinoIcons.gift_fill,
                      color: Colors.amber,
                      size: 60,
                    ),
                  const SizedBox(height: 10),
                  Text(
                    'Sent ${burst.name}!',
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Roboto',
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'To ${burst.to}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontFamily: 'Roboto',
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDoubleTapHeartOverlay() {
    if (!_showDoubleTapHeart) return const SizedBox.shrink();
    return IgnorePointer(
      child: Center(
        child: FadeTransition(
          opacity: Tween<double>(begin: 1.0, end: 0.0).animate(
            CurvedAnimation(
              parent: _doubleTapHeartAnimController,
              curve: const Interval(0.65, 1.0, curve: Curves.easeOut),
            ),
          ),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.4, end: 1.3).animate(
              CurvedAnimation(
                parent: _doubleTapHeartAnimController,
                curve: const Interval(0.0, 0.5, curve: Curves.elasticOut),
              ),
            ),
            child: const Icon(
              Icons.favorite_rounded,
              color: Color(0xFFFA22CC),
              size: 100,
              shadows: [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isVideo = _currentPost.kind == 'video';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_currentPost);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Column(
          children: [
            // 1. TOP HEADER with back navigation icon (black background for both themes)
            SafeArea(
              bottom: false,
              child: Container(
                color: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: () => Navigator.of(context).pop(_currentPost),
                    ),
                  ],
                ),
              ),
            ),

            // 2. POST (Media in center with action icons placed directly in the post itself)
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Post media filling center area
                  if (isVideo && _videoInitialized && _videoController != null)
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _togglePlayPause,
                        onDoubleTap: _onDoubleTapMedia,
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: _videoController!.value.aspectRatio,
                            child: VideoPlayer(_videoController!),
                          ),
                        ),
                      ),
                    )
                  else
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onDoubleTap: _onDoubleTapMedia,
                        child: _buildMedia(_currentPost.imageFileId),
                      ),
                    ),

                  // Video play indicator if video
                  if (isVideo && (!_videoInitialized || !_isPlaying))
                    Center(
                      child: GestureDetector(
                        onTap: _togglePlayPause,
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.45),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 2,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 36,
                            ),
                          ),
                        ),
                      ),
                    ),

                  // Double tap animated heart
                  _buildDoubleTapHeartOverlay(),

                  // Gift burst animation overlay
                  _buildGiftBurstOverlay(),

                  // Actions placed directly IN the post itself (Right side overlay)
                  Positioned(
                    right: 14,
                    bottom: 20,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Share button icon
                        _buildOverlayAction(
                          icon: LucideIcons.share2,
                          label: 'Share',
                          onTap: _handleShare,
                        ),
                        const SizedBox(height: 18),

                        // Like button icon
                        _buildOverlayAction(
                          icon: _isLiked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          iconColor: _isLiked
                              ? const Color(0xFFFA22CC)
                              : Colors.white,
                          label: _formatCount(_likeCount),
                          onTap: _handleLikeToggle,
                        ),
                        const SizedBox(height: 18),

                        // Comments button icon
                        _buildOverlayAction(
                          iconWidget: Transform.flip(
                            flipX: true,
                            child: const Icon(
                              LucideIcons.messageCircleMore,
                              color: Colors.white,
                              size: 28,
                              shadows: [
                                Shadow(blurRadius: 6, color: Colors.black87),
                              ],
                            ),
                          ),
                          label: _formatCount(_currentPost.commentCount),
                          onTap: _showCommentsSheet,
                        ),
                        const SizedBox(height: 18),

                        // Gift button icon
                        _buildOverlayAction(
                          icon: CupertinoIcons.gift_fill,
                          label: 'Gift',
                          onTap: _showGiftSheet,
                        ),
                        const SizedBox(height: 18),

                        // Three dots (...)
                        GestureDetector(
                          onTap: _showMoreOptionsSheet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: const Icon(
                              Icons.more_horiz,
                              color: Colors.white,
                              size: 28,
                              shadows: [
                                Shadow(blurRadius: 4, color: Colors.black87),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 3. BOTTOM TAB: User avatar, name, follow button right after name, and caption
            Container(
              color: Colors.black,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // User info row: Avatar + User Name + Follow button right after the name
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          _buildAuthorAvatar(
                            widget.authorAvatar.isNotEmpty
                                ? widget.authorAvatar
                                : _currentPost.authorAvatarFileId,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              widget.authorName.isNotEmpty
                                  ? widget.authorName
                                  : (_currentPost.authorName.isNotEmpty
                                      ? _currentPost.authorName
                                      : 'AmoraLiv User'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'Roboto',
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Follow button placed right after the name
                          GestureDetector(
                            onTap: () {
                              setState(() => _isFollowing = !_isFollowing);
                              widget.onToggleFollow?.call();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: _isFollowing
                                    ? Colors.white.withValues(alpha: 0.25)
                                    : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                _isFollowing ? 'Following' : 'Follow',
                                style: TextStyle(
                                  color: _isFollowing
                                      ? Colors.white
                                      : Colors.black,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Roboto',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (_currentPost.caption.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        // Caption
                        Text(
                          _currentPost.caption,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 14.5,
                            height: 1.35,
                            fontWeight: FontWeight.w400,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dedicated bottom sheet for displaying and posting comments.
class _PostCommentsBottomSheet extends ConsumerStatefulWidget {
  final FeedPost post;
  final ValueChanged<int> onCommentCountChanged;

  const _PostCommentsBottomSheet({
    required this.post,
    required this.onCommentCountChanged,
  });

  @override
  ConsumerState<_PostCommentsBottomSheet> createState() =>
      _PostCommentsBottomSheetState();
}

class _PostCommentsBottomSheetState
    extends ConsumerState<_PostCommentsBottomSheet> {
  final _commentController = TextEditingController();
  final _focusNode = FocusNode();
  List<PostComment> _comments = [];
  bool _loading = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    setState(() => _loading = true);
    try {
      final list = await ref
          .read(socialRepositoryProvider)
          .fetchComments(widget.post.id);
      if (!mounted) return;
      if (list.isNotEmpty) {
        setState(() {
          _comments = list;
          _loading = false;
        });
      } else {
        // Fall back to realistic mock comments if empty
        final fallback = MockSocialFeed.getMockComments(widget.post.id);
        setState(() {
          _comments = fallback;
          _loading = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      final fallback = MockSocialFeed.getMockComments(widget.post.id);
      setState(() {
        _comments = fallback;
        _loading = false;
      });
    }
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _submitting) return;

    _submitting = true;
    final tempId = 'local_${DateTime.now().microsecondsSinceEpoch}';
    final newComment = PostComment(
      id: tempId,
      postId: widget.post.id,
      userId: 'current_user',
      authorName: 'You',
      text: text,
      createdAt: DateTime.now().toIso8601String(),
    );

    setState(() {
      _comments = [newComment, ..._comments];
      _commentController.clear();
    });
    widget.onCommentCountChanged(_comments.length);

    try {
      await ref.read(socialRepositoryProvider).addComment(widget.post.id, text);
    } catch (_) {}

    _submitting = false;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.65,
      decoration: const BoxDecoration(
        color: Color(0xFF141218),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: Colors.white12, width: 1),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          // Drag handle
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(height: 10),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  'Comments (${_comments.length})',
                  style: const TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Colors.white70,
                    size: 22,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white12),

          // Comments list
          Expanded(
            child: _loading
                ? const Center(
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFFFA22CC),
                      ),
                    ),
                  )
                : _comments.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Transform.flip(
                              flipX: true,
                              child: const Icon(
                                LucideIcons.messageCircleMore,
                                color: Colors.white24,
                                size: 44,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'No comments yet. Say something friendly!',
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        itemCount: _comments.length,
                        itemBuilder: (ctx, i) {
                          final c = _comments[i];
                          return _buildCommentTile(c);
                        },
                      ),
          ),

          // Input field row pinned to bottom with keyboard padding
          Container(
            padding: EdgeInsets.fromLTRB(12, 10, 12, 12 + bottomInset),
            decoration: const BoxDecoration(
              color: Color(0xFF1B1922),
              border: Border(
                top: BorderSide(color: Colors.white10, width: 1),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                          width: 1,
                        ),
                      ),
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          inputDecorationTheme: const InputDecorationTheme(
                            filled: false,
                            fillColor: Colors.transparent,
                            hoverColor: Colors.transparent,
                            focusColor: Colors.transparent,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                          ),
                        ),
                        child: TextField(
                          controller: _commentController,
                          focusNode: _focusNode,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontFamily: 'Roboto',
                          ),
                          cursorColor: const Color(0xFFFA22CC),
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendComment(),
                          decoration: InputDecoration(
                            isDense: true,
                            filled: false,
                            fillColor: Colors.transparent,
                            hoverColor: Colors.transparent,
                            focusColor: Colors.transparent,
                            hintText: 'Add a comment...',
                            hintStyle: TextStyle(
                              color: Colors.white.withValues(alpha: 0.45),
                              fontSize: 14,
                              fontFamily: 'Roboto',
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TapBounce(
                    onTap: _sendComment,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Color(0xFFFA22CC), Color(0xFF936CE0)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.arrow_upward_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openUserProfile(BuildContext context, PostComment c) {
    final userId =
        c.userId.isNotEmpty ? c.userId : 'user_${c.authorName.toLowerCase()}';
    final name = c.authorName.isNotEmpty ? c.authorName : 'Creator';
    final isFollowing = ref.read(followingMapProvider)[userId] ?? false;
    ref.read(followingMapProvider.notifier).seedStatus(userId, isFollowing);

    // Realistic avatar matching commenter name or fallback
    String avatar = 'assets/images/live/live_host_01.jpg';
    final lower = name.toLowerCase();
    if (lower.contains('ananya')) {
      avatar = 'assets/images/couples/couple_01.jpg';
    } else if (lower.contains('kabir')) {
      avatar = 'assets/images/couples/couple_02.jpg';
    } else if (lower.contains('tara')) {
      avatar = 'assets/images/couples/couple_03.jpg';
    } else if (lower.contains('rohan')) {
      avatar = 'assets/images/couples/couple_04.jpg';
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileViewScreen(
          authId: userId,
          displayName: name,
          initialFollowing: isFollowing,
          avatarUrl: avatar.isNotEmpty ? avatar : null,
        ),
      ),
    );
  }

  Widget _buildCommentTile(PostComment c) {
    DateTime? dt = DateTime.tryParse(c.createdAt);
    final timeStr = dt != null ? timeago.format(dt) : 'Just now';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openUserProfile(context, c),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openUserProfile(context, c),
            child: CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFF936CE0).withValues(alpha: 0.45),
              child: Text(
                c.authorName.isNotEmpty
                    ? c.authorName.characters.first.toUpperCase()
                    : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _openUserProfile(context, c),
                      child: Text(
                        c.authorName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          fontFamily: 'Roboto',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      timeStr,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.45),
                        fontSize: 11,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  c.text,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 13.5,
                    height: 1.3,
                    fontFamily: 'Roboto',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
}
