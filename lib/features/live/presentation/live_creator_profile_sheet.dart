import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/widgets/amoraliv_widgets.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../profile/data/blocked_users_provider.dart';
import '../../profile/data/managed_admins_provider.dart';
import '../../profile/presentation/profile_post_viewer_screen.dart';
import '../../social/data/social_repository.dart';
import '../../social/presentation/social_providers.dart';
import '../data/live_repository.dart';

enum CreatorMediaType { photo, video }

class CreatorMediaItem {
  final String id;
  final CreatorMediaType type;
  final String asset;
  final String? duration;
  final String title;
  final bool isExclusive;
  final int price;

  const CreatorMediaItem({
    required this.id,
    required this.type,
    required this.asset,
    this.duration,
    required this.title,
    this.isExclusive = false,
    this.price = 0,
  });
}

class LiveCreatorProfileSheet extends ConsumerStatefulWidget {
  final LiveRoom room;
  final bool isFollowing;
  final VoidCallback onToggleFollow;
  final VoidCallback onOpenMessage;
  final VoidCallback onSendRose;
  final VoidCallback? onClose;
  final double? topPadding;
  final VoidCallback? onShare;
  final VoidCallback? onOpenBecomeAFan;

  const LiveCreatorProfileSheet({
    super.key,
    required this.room,
    required this.isFollowing,
    required this.onToggleFollow,
    required this.onOpenMessage,
    required this.onSendRose,
    this.onClose,
    this.topPadding,
    this.onShare,
    this.onOpenBecomeAFan,
  });

  @override
  ConsumerState<LiveCreatorProfileSheet> createState() =>
      _LiveCreatorProfileSheetState();
}

class _LiveCreatorProfileSheetState
    extends ConsumerState<LiveCreatorProfileSheet> {
  late final DraggableScrollableController _sheetController;
  bool? _localFollowing;
  bool _fanClicked = false;

  void _toggleFollow(bool currentStatus) {
    final next = !currentStatus;
    setState(() {
      _localFollowing = next;
    });
    widget.onToggleFollow();
  }

  Future<void> _handleShare() async {
    if (widget.onShare != null) {
      widget.onShare!();
      return;
    }
    try {
      final host = widget.room.hostName.trim().isNotEmpty
          ? widget.room.hostName.trim()
          : 'creator';
      final title = widget.room.title.trim().isNotEmpty
          ? ' "${widget.room.title.trim()}"'
          : '';
      final text =
          'Watch $host live on AmoraLiv$title! Join the stream now: https://amoraliv.app/live/${widget.room.id}';
      final box = context.findRenderObject() as RenderBox?;
      final origin =
          box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: 'Join $host on AmoraLiv Live',
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      debugPrint('Share error: $e');
    }
  }

  int _selectedTabIndex = 0; // 0: All, 1: Videos, 2: Exclusive

  final List<CreatorMediaItem> _mediaItems = const [
    CreatorMediaItem(
      id: 'm1',
      type: CreatorMediaType.photo,
      asset: 'assets/images/live/creator_media_01.jpg',
      title: 'Beach day sunshine 🌊',
    ),
    CreatorMediaItem(
      id: 'm2',
      type: CreatorMediaType.video,
      asset: 'assets/images/live/creator_media_02.jpg',
      duration: '2:15',
      title: 'City skyline sunset 🌆',
    ),
    CreatorMediaItem(
      id: 'm3',
      type: CreatorMediaType.photo,
      asset: 'assets/images/live/creator_media_03.jpg',
      title: 'Summer berries 🍓',
    ),
    CreatorMediaItem(
      id: 'm4',
      type: CreatorMediaType.video,
      asset: 'assets/images/live/creator_media_04.jpg',
      duration: '0:45',
      title: 'Night breeze on the bay 🌙',
    ),
    CreatorMediaItem(
      id: 'm5',
      type: CreatorMediaType.photo,
      asset: 'assets/images/live/creator_media_05.jpg',
      title: 'Dramatic cloudscapes ☁️',
    ),
    CreatorMediaItem(
      id: 'm6',
      type: CreatorMediaType.video,
      asset: 'assets/images/live/creator_media_06.jpg',
      duration: '3:30',
      title: 'Misty peak mountain hike 🏔️',
    ),
    CreatorMediaItem(
      id: 'm7',
      type: CreatorMediaType.photo,
      asset: 'assets/images/live/creator_media_07.jpg',
      title: 'Architecture & sunny palms 🌴',
    ),
    CreatorMediaItem(
      id: 'm8',
      type: CreatorMediaType.video,
      asset: 'assets/images/live/creator_media_08.jpg',
      duration: '1:20',
      title: 'Golden hour field walk 🌾',
    ),
    CreatorMediaItem(
      id: 'm9',
      type: CreatorMediaType.photo,
      asset: 'assets/images/live/creator_media_09.jpg',
      title: 'Nordic mountain volcanic slope ⛰️',
    ),
    CreatorMediaItem(
      id: 'm10',
      type: CreatorMediaType.photo,
      asset: 'assets/images/live/creator_exclusive_01.jpg',
      title: 'Exclusive VIP Beach Shoot 💎',
      isExclusive: true,
      price: 899,
    ),
    CreatorMediaItem(
      id: 'm11',
      type: CreatorMediaType.video,
      asset: 'assets/images/live/creator_exclusive_02.jpg',
      duration: '1:45',
      title: 'Acoustic Backstage Rehearsal 🎸',
      isExclusive: true,
      price: 399,
    ),
    CreatorMediaItem(
      id: 'm12',
      type: CreatorMediaType.photo,
      asset: 'assets/images/live/creator_exclusive_03.jpg',
      title: 'Exclusive Fan Appreciation Pic 💝',
      isExclusive: true,
      price: 199,
    ),
    CreatorMediaItem(
      id: 'm13',
      type: CreatorMediaType.video,
      asset: 'assets/images/live/creator_exclusive_04.jpg',
      duration: '2:00',
      title: 'Late Night Live Stories 🌙',
      isExclusive: true,
      price: 799,
    ),
  ];

  List<CreatorMediaItem> get _displayedItems {
    if (_selectedTabIndex == 1) {
      return _mediaItems.where((m) => m.type == CreatorMediaType.video).toList();
    } else if (_selectedTabIndex == 2) {
      return _mediaItems.where((m) => m.isExclusive).toList();
    } else {
      return _mediaItems;
    }
  }

  @override
  void initState() {
    super.initState();
    _sheetController = DraggableScrollableController();
  }

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  void _expandSheet() {
    if (_sheetController.isAttached) {
      _sheetController.animateTo(
        1.0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _collapseSheet() {
    if (_sheetController.isAttached) {
      _sheetController.animateTo(
        0.46,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  static const List<String> _realProfileImages = [
    'assets/images/live/live_host_01.jpg',
    'assets/images/live/live_host_02.jpg',
    'assets/images/live/live_host_03.jpg',
    'assets/images/live/live_host_04.jpg',
    'assets/images/live/live_host_05.jpg',
    'assets/images/live/live_host_06.jpg',
  ];

  static String _realProfileImageFor(String seed) {
    if (seed.isEmpty) return _realProfileImages[0];
    final idx =
        seed.codeUnits.fold(0, (a, b) => a + b).abs() % _realProfileImages.length;
    return _realProfileImages[idx];
  }

  String _resolveCreatorAvatar() {
    final hostAvatar = widget.room.hostAvatarFileId.trim();
    final rawAsset = widget.room.avatarAsset?.trim() ?? '';
    final rawFallback = widget.room.assetFallback?.trim() ?? '';

    if (hostAvatar.isNotEmpty) {
      if (hostAvatar.startsWith('http://') ||
          hostAvatar.startsWith('https://') ||
          hostAvatar.startsWith('assets/') ||
          hostAvatar.startsWith('/') ||
          hostAvatar.contains(r':\')) {
        return hostAvatar;
      }
      return ref.read(socialRepositoryProvider).avatarUrl(hostAvatar);
    }

    if (rawAsset.isNotEmpty &&
        !rawAsset.contains('avatar_diana') &&
        !rawAsset.contains('avatar_paul') &&
        !rawAsset.contains('admin_1')) {
      return rawAsset;
    }

    if (rawFallback.isNotEmpty &&
        !rawFallback.contains('explore_lake') &&
        !rawFallback.contains('admin_1')) {
      return rawFallback;
    }

    return _realProfileImageFor(widget.room.hostName);
  }

  void _openMediaItem(
    BuildContext context,
    CreatorMediaItem item,
    String displayName,
    bool isFollowing,
  ) {
    final avatar = _resolveCreatorAvatar();

    final feedPost = FeedPost(
      id: item.id,
      authorId: widget.room.hostId,
      authorName: displayName,
      authorAvatarFileId: avatar,
      imageFileId: item.asset,
      caption: item.title,
      likeCount: 248,
      commentCount: 18,
      liked: false,
      createdAt: DateTime.now().toIso8601String(),
      kind: item.type == CreatorMediaType.video ? 'video' : 'post',
    );

    Navigator.of(context).push<FeedPost>(
      MaterialPageRoute(
        builder: (_) => ProfilePostViewerScreen(
          post: feedPost,
          authorName: displayName,
          authorAvatar: avatar,
          initialFollowing: isFollowing,
          onToggleFollow: () => _toggleFollow(isFollowing),
          onShare: () async {
            final text =
                'Check out $displayName\'s post on AmoraLiv: https://amoraliv.app/post/${feedPost.id}';
            final box = context.findRenderObject() as RenderBox?;
            final origin =
                box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;
            try {
              await SharePlus.instance.share(
                ShareParams(
                  text: text,
                  subject: '$displayName\'s post on AmoraLiv',
                  sharePositionOrigin: origin,
                ),
              );
            } catch (_) {}
          },
          onToggleLike: (before) async {
            return before.copyWith(
              liked: !before.liked,
              likeCount:
                  before.liked ? before.likeCount - 1 : before.likeCount + 1,
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hostKey = widget.room.hostId.isNotEmpty
        ? widget.room.hostId
        : (widget.room.id.isNotEmpty ? widget.room.id : 'host');
    final followingMap = ref.watch(followingMapProvider);
    final isFollowing =
        followingMap[hostKey] ?? _localFollowing ?? widget.isFollowing;

    final displayName = widget.room.hostName.trim().isNotEmpty
        ? widget.room.hostName.trim()
        : 'Jenni';
    final handle = widget.room.hostName.trim().isNotEmpty
        ? (widget.room.hostName.toLowerCase().contains('jenni')
            ? '@Jenni-26'
            : '@${displayName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}')
        : '@Jenni-26';

    final String avatar = _resolveCreatorAvatar();

    return SizedBox(
      height: MediaQuery.of(context).size.height,
      child: Stack(
        children: [
          // Top bar in collapsed state (Reference Image 1: ← Tap to Join ➦ ⋮)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: _sheetController,
              builder: (context, _) {
                final currentSize =
                    _sheetController.isAttached ? _sheetController.size : 0.46;
                final expandProgress =
                    ((currentSize - 0.46) / (1.0 - 0.46)).clamp(0.0, 1.0);
                final collapsedOpacity =
                    (1.0 - (expandProgress * 2.5)).clamp(0.0, 1.0);

                if (collapsedOpacity <= 0) return const SizedBox.shrink();

                final mediaQuery = MediaQuery.of(context);
                final statusBarHeight = widget.topPadding ??
                    (mediaQuery.viewPadding.top > 0
                        ? mediaQuery.viewPadding.top
                        : mediaQuery.padding.top);
                final safeTop = (statusBarHeight > 0 ? statusBarHeight : 24.0) + 8.0;

                return Opacity(
                  opacity: collapsedOpacity,
                  child: Container(
                    padding: EdgeInsets.only(
                      top: safeTop,
                      left: 8,
                      right: 8,
                      bottom: 12,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.65),
                          Colors.black.withValues(alpha: 0.25),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.70, 1.0],
                      ),
                    ),
                    child: SizedBox(
                      height: 48,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Left: Back button to close popup
                          Positioned(
                            left: 4,
                            child: TapBounce(
                              onTap: () {
                                if (widget.onClose != null) {
                                  widget.onClose!();
                                } else {
                                  Navigator.of(context).pop();
                                }
                              },
                              child: Container(
                                width: 44,
                                height: 44,
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.arrow_back_rounded,
                                  color: Colors.white,
                                  size: 26,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black,
                                      blurRadius: 10,
                                      offset: Offset(0, 1),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),


                          // Right: Share (➦) and More (⋮)
                          Positioned(
                            right: 4,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TapBounce(
                                  onTap: _handleShare,
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    alignment: Alignment.center,
                                    child: Transform.flip(
                                      flipX: true,
                                      child: const Icon(
                                        Icons.reply_rounded,
                                        color: Colors.white,
                                        size: 26,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black,
                                            blurRadius: 10,
                                            offset: Offset(0, 1),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                TapBounce(
                                  onTap: () => _showCreatorMoreMenu(
                                      context, displayName, handle),
                                  child: Container(
                                    width: 44,
                                    height: 44,
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.more_vert_rounded,
                                      color: Colors.white,
                                      size: 26,
                                      shadows: [
                                        Shadow(
                                          color: Colors.black,
                                          blurRadius: 10,
                                          offset: Offset(0, 1),
                                        ),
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
                  ),
                );
              },
            ),
          ),

          // Draggable Bottom Sheet containing profile and expanded posts
          Positioned.fill(
            child: DraggableScrollableSheet(
              controller: _sheetController,
              initialChildSize: 0.46,
              minChildSize: 0.32,
              maxChildSize: 1.0,
              snap: true,
              snapSizes: const [0.46, 1.0],
              builder: (context, scrollController) {
                return AnimatedBuilder(
                  animation: _sheetController,
                  builder: (context, child) {
                    final currentSize =
                        _sheetController.isAttached ? _sheetController.size : 0.46;
                    // 0.0 at collapsed (0.46), 1.0 at expanded (1.0)
                    final expandProgress =
                        ((currentSize - 0.46) / (1.0 - 0.46)).clamp(0.0, 1.0);

                    return ClipRRect(
                      borderRadius: BorderRadius.vertical(
                          top: Radius.circular(28 * (1.0 - expandProgress))),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Color.lerp(
                            Colors.transparent,
                            Colors.black,
                            expandProgress,
                          ),
                          borderRadius: BorderRadius.vertical(
                              top: Radius.circular(28 * (1.0 - expandProgress))),
                        ),
                        child: Stack(
                          children: [
                            // Scrollable content area
                            CustomScrollView(
                              controller: scrollController,
                              physics: const ClampingScrollPhysics(),
                              slivers: [
                                SliverToBoxAdapter(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Top chevron / drag indicator (only in collapsed state)
                                      if (expandProgress < 0.4)
                                        GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: _expandSheet,
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                                top: 10, bottom: 4),
                                            child: Center(
                                              child: _buildSwipeUpChevrons(),
                                            ),
                                          ),
                                        ),

                                      // Collapsed Profile Content - only in collapsed state
                                      if (expandProgress < 0.5)
                                        Opacity(
                                          opacity: (1.0 - (expandProgress / 0.5))
                                              .clamp(0.0, 1.0),
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.translucent,
                                            onVerticalDragEnd: (details) {
                                              if (details.primaryVelocity !=
                                                      null &&
                                                  details.primaryVelocity! <
                                                      -100) {
                                                _expandSheet();
                                              }
                                            },
                                            child: _buildCollapsedContent(
                                              displayName: displayName,
                                              handle: handle,
                                              isFollowing: isFollowing,
                                            ),
                                          ),
                                        ),

                                      // Expanded Profile Content (User Profile Page Style) - only in expanded state
                                      if (expandProgress > 0.15)
                                        Opacity(
                                          opacity: ((expandProgress - 0.15) / 0.85)
                                              .clamp(0.0, 1.0),
                                          child: _buildExpandedProfile(
                                            displayName: displayName,
                                            handle: handle,
                                            isFollowing: isFollowing,
                                            avatar: avatar,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),

                                // 3-Column Grid of Media
                                if (expandProgress > 0.15)
                                  SliverPadding(
                                    padding: EdgeInsets.only(
                                      top: 4,
                                      bottom: MediaQuery.of(context).padding.bottom + 24,
                                    ),
                                    sliver: SliverGrid(
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        mainAxisSpacing: 2,
                                        crossAxisSpacing: 2,
                                        childAspectRatio: 0.605,
                                      ),
                                      delegate: SliverChildBuilderDelegate(
                                        (context, index) {
                                          final items = _displayedItems;
                                          if (index >= items.length) return null;
                                          return _buildMediaGridTile(
                                            items[index],
                                            handle,
                                            displayName,
                                            isFollowing,
                                          );
                                        },
                                        childCount: _displayedItems.length,
                                      ),
                                    ),
                                  ),
                              ],
                            ),

                            // Fixed Bottom Action Bar (Message Me + Rose button - visible only in collapsed state)
                            if (expandProgress < 0.25)
                              Positioned(
                                left: 16,
                                right: 16,
                                bottom:
                                    MediaQuery.of(context).padding.bottom + 12,
                                child: Opacity(
                                  opacity: (1.0 - (expandProgress * 4)).clamp(0.0, 1.0),
                                  child: _buildBottomActionBar(),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ─── Swipe Up Chevron Indicator ──────────────────────────────────────────

  Widget _buildSwipeUpChevrons() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.keyboard_arrow_up_rounded,
          color: Colors.white.withValues(alpha: 0.95),
          size: 26,
        ),
        Transform.translate(
          offset: const Offset(0, -12),
          child: Icon(
            Icons.keyboard_arrow_up_rounded,
            color: Colors.white.withValues(alpha: 0.65),
            size: 26,
          ),
        ),
      ],
    );
  }

  // ─── Collapsed Profile Content (Reference Image 1) ───────────────────────

  Widget _buildCollapsedContent({
    required String displayName,
    required String handle,
    required bool isFollowing,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 80),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row with handle, display name, verified badge, and + Follow button
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Display name + Pink verified burst checkmark
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '🎀 $displayName 🎸',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              fontFamily: 'Roboto',
                              letterSpacing: 0.3,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFA22CC),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 11,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),

                    // Handle / Nickname
                    Text(
                      handle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.60),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Blue pill badge: ★ Amora Artist
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E88E5),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.star_rounded, color: Colors.white, size: 13),
                          SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Amora Artist',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Roboto',
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Follow / Star Button
              TapBounce(
                onTap: () {
                  if (isFollowing) {
                    Navigator.of(context).pop();
                    widget.onOpenBecomeAFan?.call();
                  } else {
                    _toggleFollow(isFollowing);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 38,
                  width: isFollowing ? 38 : 110,
                  alignment: Alignment.center,
                  padding: isFollowing
                      ? EdgeInsets.zero
                      : const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(19),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFA22CC).withValues(alpha: 0.45),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: isFollowing
                        ? const Icon(
                            Icons.star_rounded,
                            key: ValueKey('star'),
                            color: Colors.white,
                            size: 24,
                          )
                        : const SingleChildScrollView(
                            key: ValueKey('follow'),
                            scrollDirection: Axis.horizontal,
                            physics: NeverScrollableScrollPhysics(),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Follow',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.5,
                                    fontFamily: 'Roboto',
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 4 Stats row: Followers, Following, Earned, Fans
          Row(
            children: [
              Expanded(child: _buildStatColumn('Followers', isFollowing ? '14.52K' : '14.51K')),
              Expanded(child: _buildStatColumn('Following', '280')),
              Expanded(child: _buildStatColumn('Earned', '💎 4.92M')),
              Expanded(child: _buildStatColumn('Fans', '2')),
            ],
          ),
          const SizedBox(height: 12),

          // Age and Place
          Text(
            'Philippines, 24 y.o.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 13,
              fontWeight: FontWeight.w400,
              fontFamily: 'Roboto',
            ),
          ),
          const SizedBox(height: 6),

          // Bio / Description
          Text(
            '🎤 Some feelings sound better on guitar. 🎸\nLooking for honesty & consistency',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 13.5,
              height: 1.45,
              fontWeight: FontWeight.w400,
              fontFamily: 'Roboto',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    final isDiamond = value.startsWith('💎');
    final displayValue =
        isDiamond ? value.replaceFirst('💎', '').trim() : value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 22,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (isDiamond) ...[
                  const Text('💎', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 3),
                ],
                Flexible(
                  child: Text(
                    displayValue,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 16,
          child: Center(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 12,
                fontWeight: FontWeight.w400,
                fontFamily: 'Roboto',
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
    );
  }

  // ─── Expanded Creator Profile (Reference: User Profile Page) ──────────────

  Widget _buildExpandedProfile({
    required String displayName,
    required String handle,
    required bool isFollowing,
    required String avatar,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Ambient Cover Image with Top Nav Bar Layered on top (Reference: ProfileViewScreen Section 1)
        Stack(
          children: [
            // Ambient Cover Image filling the hero profile header background
            Positioned.fill(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildCoverImage(avatar),
                  // Smooth gradient blending down into pure black background
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.60),
                          Colors.black.withValues(alpha: 0.06),
                          Colors.black.withValues(alpha: 0.88),
                          Colors.black,
                        ],
                        stops: const [0.0, 0.26, 0.68, 0.96],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Foreground: Top Bar floating over cover photo + Spacing + Profile Details
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildReferenceTopBar(
                  displayName: displayName,
                  handle: handle,
                ),

                // Generous responsive spacing pushing profile details down so creator's face is clearly visible
                SizedBox(
                  height: (MediaQuery.sizeOf(context).height * 0.22)
                      .clamp(160.0, 220.0),
                ),

                // Profile Details Area (Style Reference: ProfileViewScreen Section 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // 1. Name + Blue Verified Checkmark Badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Roboto',
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.verified, color: Colors.blue, size: 20),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // 2. Nickname / Handle
                      Text(
                        handle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.60),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w400,
                          fontFamily: 'Roboto',
                        ),
                      ),

                      const SizedBox(height: 16),

                      // 3. Stats Row: Followers, Following, Earned, Fans
                      Row(
                        children: [
                          Expanded(
                            child: _buildProfileStatCol(
                              'Followers',
                              isFollowing ? '14.52K' : '14.51K',
                            ),
                          ),
                          Expanded(
                            child: _buildProfileStatCol(
                              'Following',
                              '280',
                            ),
                          ),
                          Expanded(
                            child: _buildProfileStatCol(
                              'Earned',
                              '💎 4.92M',
                            ),
                          ),
                          Expanded(
                            child: _buildProfileStatCol(
                              'Fans',
                              '2',
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // 4. Age and Place
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'Philippines, 24 y.o.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ),

                      // 5. Description (Bio)
                      Text(
                        '🎤 Some feelings sound better on guitar. 🎸\nLooking for honesty & consistency',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Action Buttons Row: Follow/Unfollow, Message, Gift, Fan
                      _buildExpandedActionButtonsRow(
                        isFollowing: isFollowing,
                        displayName: displayName,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),

        const SizedBox(height: 14),

        // Tabs Row: All | Videos | Exclusive (with bottom border matching ProfileViewScreen)
        _buildReferenceTabsRow(),
      ],
    );
  }

  Widget _buildCoverImage(String avatar) {
    if (avatar.startsWith('http://') || avatar.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: avatar,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorWidget: (_, _, _) => Image.asset(
          _realProfileImageFor(widget.room.hostName),
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
      );
    }
    if (avatar.startsWith('/') ||
        avatar.contains(r':\') ||
        File(avatar).existsSync()) {
      return Image.file(
        File(avatar),
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
      );
    }
    if (avatar.startsWith('assets/')) {
      return Image.asset(
        avatar,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        errorBuilder: (_, _, _) => Image.asset(
          _realProfileImageFor(widget.room.hostName),
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
      );
    }
    return Image.asset(
      _realProfileImageFor(widget.room.hostName),
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
    );
  }

  Widget _buildProfileStatCol(String label, String value) {
    final isDiamond = value.startsWith('💎');
    final displayValue =
        isDiamond ? value.replaceFirst('💎', '').trim() : value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 22,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (isDiamond) ...[
                  const Text('💎', style: TextStyle(fontSize: 12)),
                  const SizedBox(width: 3),
                ],
                Flexible(
                  child: Text(
                    displayValue,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 16,
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 12,
                fontWeight: FontWeight.w400,
                fontFamily: 'Roboto',
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildExpandedActionButtonsRow({
    required bool isFollowing,
    required String displayName,
  }) {
    if (!isFollowing) {
      return Row(
        children: [
          // Follow button using the app's consistent brand gradient
          Expanded(
            child: TapBounce(
              onTap: () => _toggleFollow(isFollowing),
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFFFA22CC),
                      Color(0xFF936CE0),
                      Color(0xFF34ACEA),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFA22CC).withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Text(
                  'Follow',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Roboto',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Chat icon circular button with thin white border
          TapBounce(
            onTap: widget.onOpenMessage,
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 1.5,
                ),
              ),
              child: const LiveCommentIcon(
                size: 22,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Gift icon circular button with thin white border
          TapBounce(
            onTap: widget.onSendRose,
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 1.5,
                ),
              ),
              child: const Icon(
                LucideIcons.gift,
                size: 22,
                color: Colors.white,
              ),
            ),
          ),
        ],
      );
    }

    // Following State (Reference Image: Unfollow, Message, Heart, Gift)
    return Row(
      children: [
        // Unfollow outlined stadium pill button
        Expanded(
          child: TapBounce(
            onTap: () => _toggleFollow(isFollowing),
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white,
                  width: 1.5,
                ),
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Unfollow',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Message outlined stadium pill button
        Expanded(
          child: TapBounce(
            onTap: widget.onOpenMessage,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white,
                  width: 1.5,
                ),
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.near_me_outlined,
                        size: 17,
                        color: Colors.white,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Message',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Roboto',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Become a Fan heart circular button with thin white border
        TapBounce(
          onTap: () {
            setState(() {
              _fanClicked = !_fanClicked;
            });
            widget.onOpenBecomeAFan?.call();
          },
          child: Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: 1.5,
              ),
            ),
            child: _fanClicked
                ? const Icon(
                    Icons.favorite_rounded,
                    color: Color(0xFFFF4A73),
                    size: 22,
                  )
                : const Icon(
                    LucideIcons.heartPlus,
                    color: Colors.white,
                    size: 22,
                  ),
          ),
        ),
        const SizedBox(width: 8),

        // Gift icon circular button with thin white border
        TapBounce(
          onTap: widget.onSendRose,
          child: Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: 1.5,
              ),
            ),
            child: const Icon(
              LucideIcons.gift,
              size: 22,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  // ─── Uploaded Reference Expanded Top Bar (@Jenni-26 ··· ✕) ─────────────────

  Widget _buildReferenceTopBar({
    required String displayName,
    required String handle,
  }) {
    final mediaQuery = MediaQuery.of(context);
    final statusBarHeight = widget.topPadding ??
        (mediaQuery.viewPadding.top > 0
            ? mediaQuery.viewPadding.top
            : mediaQuery.padding.top);
    final safeTop = statusBarHeight > 0 ? statusBarHeight : 24.0;

    return Padding(
      padding: EdgeInsets.only(
        top: safeTop,
        left: 16,
        right: 12,
        bottom: 4,
      ),
      child: SizedBox(
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Left: Back arrow button to collapse back
            Positioned(
              left: 0,
              child: TapBounce(
                onTap: () {
                  if (_sheetController.isAttached &&
                      _sheetController.size > 0.5) {
                    _collapseSheet();
                  } else if (widget.onClose != null) {
                    widget.onClose!();
                  } else {
                    Navigator.of(context).pop();
                  }
                },
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),

            // Center: Creator Handle (@Jenni-26)
            Center(
              child: Text(
                handle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18.5,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Roboto',
                  letterSpacing: 0.2,
                ),
              ),
            ),

            // Right: 3 Dots Menu (···) and Close Button (✕)
            Positioned(
              right: 0,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TapBounce(
                    onTap: () => _showCreatorMoreMenu(context, displayName, handle),
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.more_horiz_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TapBounce(
                    onTap: () {
                      if (_sheetController.isAttached &&
                          _sheetController.size > 0.5) {
                        _collapseSheet();
                      } else if (widget.onClose != null) {
                        widget.onClose!();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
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

  // ─── Uploaded Reference Tabs Row (All | Videos | Exclusive) ───────────────

  Widget _buildReferenceTabsRow() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Color(0xFF333333),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildReferenceTab(
              index: 0,
              icon: Icons.grid_view_rounded,
              label: 'All',
            ),
          ),
          Expanded(
            child: _buildReferenceTab(
              index: 1,
              icon: Icons.play_circle_outline_rounded,
              label: 'Videos',
            ),
          ),
          Expanded(
            child: _buildReferenceTab(
              index: 2,
              icon: Icons.favorite_border_rounded,
              label: 'Exclusive',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReferenceTab({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = _selectedTabIndex == index;
    const activeColor = Color(0xFFFA22CC);
    final inactiveColor = Colors.white.withValues(alpha: 0.85);
    final color = isSelected ? activeColor : inactiveColor;

    return TapBounce(
      onTap: () {
        setState(() {
          _selectedTabIndex = index;
        });
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: color,
            size: 22,
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              fontFamily: 'Roboto',
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Uploaded Reference 3-Column Media Grid Tile ──────────────────────────

  Widget _buildMediaGridTile(
    CreatorMediaItem item,
    String handle,
    String displayName,
    bool isFollowing,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        _openMediaItem(context, item, displayName, isFollowing);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Base image asset
          Image.asset(
            item.asset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              color: const Color(0xFF1B1A28),
              child: const Center(
                child: Icon(Icons.broken_image_rounded, color: Colors.white38),
              ),
            ),
          ),

          // For video items
          if (item.type == CreatorMediaType.video) ...[
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.4),
                  color: Colors.black.withValues(alpha: 0.25),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 15,
                ),
              ),
            ),
            if (item.duration != null)
              Positioned(
                bottom: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    item.duration!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  // ─── 3 Dots Menu: Creator Options ─────────────────────────────────────────

  void _showCreatorMoreMenu(BuildContext context, String displayName, String handle) {
    const dangerColor = Color(0xFFFF4D4F);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF000000),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 18),

              // Centered creator handle
              Center(
                child: Text(
                  handle,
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

              // 1. Make Admin
              _buildMoreMenuItem(
                icon: const Icon(
                  Icons.admin_panel_settings_outlined,
                  color: Colors.white,
                  size: 26,
                ),
                title: 'Make Admin',
                textColor: Colors.white,
                onTap: () {
                  Navigator.of(ctx).pop();
                  _showMakeAdminConfirmationSheet(context, displayName, handle);
                },
              ),

              // 2. Block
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
                  _showBlockConfirmationSheet(context, displayName, handle);
                },
              ),

              // 3. Mute
              _buildMoreMenuItem(
                icon: const Icon(
                  Icons.volume_off_rounded,
                  color: Colors.white,
                  size: 26,
                ),
                title: 'Mute',
                textColor: Colors.white,
                onTap: () {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$displayName has been muted in this room.'),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: const Color(0xFF161524),
                    ),
                  );
                },
              ),

              // 4. Kick Out
              _buildMoreMenuItem(
                icon: const Icon(
                  Icons.logout_rounded,
                  color: dangerColor,
                  size: 26,
                ),
                title: 'Kick Out',
                textColor: dangerColor,
                onTap: () {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$displayName was kicked out of this live stream.'),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: dangerColor,
                    ),
                  );
                },
              ),

              // 5. Report
              _buildMoreMenuItem(
                icon: const Icon(
                  Icons.flag_outlined,
                  color: dangerColor,
                  size: 26,
                ),
                title: 'Report',
                textColor: dangerColor,
                onTap: () {
                  Navigator.of(ctx).pop();
                  _showReportSheet(context, displayName);
                },
              ),

              const SizedBox(height: 18),
            ],
          ),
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

  // ─── Make Admin Confirmation Bottom Sheet ─────────────────────────────────

  void _showMakeAdminConfirmationSheet(
    BuildContext context,
    String displayName,
    String handle,
  ) {
    final hostKey = widget.room.hostId.isNotEmpty
        ? widget.room.hostId
        : (widget.room.id.isNotEmpty ? widget.room.id : 'host_$displayName');

    final avatar = _resolveCreatorAvatar();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF161524),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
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
                'Make $displayName Admin',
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
                "Are you sure you want to make $displayName an admin? Admins can help moderate and manage your live stream.",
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
                icon: Icons.admin_panel_settings_outlined,
                text: "Admins can mute and moderate chat during your live streams.",
              ),
              const SizedBox(height: 16),
              _buildBlockBullet(
                icon: Icons.people_outline,
                text: "User will be added to your Manage Admins list in My Account.",
              ),
              const SizedBox(height: 16),
              _buildBlockBullet(
                icon: Icons.shield_outlined,
                text: "You can toggle admin status or revoke permissions at any time.",
              ),
              const SizedBox(height: 32),
              TapBounce(
                onTap: () {
                  ref.read(managedAdminsProvider.notifier).addAdmin(
                    ManagedAdmin(
                      id: hostKey,
                      name: displayName,
                      avatarAsset: avatar,
                      handle: handle,
                      isShieldActive: true,
                      addedAt: DateTime.now(),
                    ),
                  );

                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '$displayName is now an admin of this live stream.',
                      ),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: const Color(0xFF161524),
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
                    'Make Admin',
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
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                      width: 1,
                    ),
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

  // ─── Block Confirmation Bottom Sheet ──────────────────────────────────────

  void _showBlockConfirmationSheet(
    BuildContext context,
    String displayName,
    String handle,
  ) {
    final hostKey = widget.room.hostId.isNotEmpty
        ? widget.room.hostId
        : (widget.room.id.isNotEmpty ? widget.room.id : 'host');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF161524),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top drag handle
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

              // Title: Block <displayName>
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

              // Subtitle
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

              // Bullet 1
              _buildBlockBullet(
                icon: Icons.block_rounded,
                text: "You can no longer access blocked user's content.",
              ),
              const SizedBox(height: 16),

              // Bullet 2
              _buildBlockBullet(
                icon: Icons.settings_outlined,
                text: 'You can unblock user at any time.',
              ),
              const SizedBox(height: 16),

              // Bullet 3
              _buildBlockBullet(
                icon: Icons.person_add_disabled_outlined,
                text: 'All new or future accounts by user will be blocked.',
              ),
              const SizedBox(height: 32),

              // Pink gradient Block button
              TapBounce(
                onTap: () {
                  ref.read(blockedUsersProvider.notifier).blockUser(
                    BlockedUser(
                      id: hostKey,
                      displayName: displayName,
                      handle: handle,
                      avatarAsset: _resolveCreatorAvatar(),
                      blockedAt: DateTime.now(),
                    ),
                  );

                  Navigator.of(ctx).pop();
                  if (widget.onClose != null) {
                    widget.onClose!();
                  } else {
                    Navigator.of(context).pop();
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

              // Dark Cancel button
              TapBounce(
                onTap: () => Navigator.of(ctx).pop(),
                child: Container(
                  height: 50,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                      width: 1,
                    ),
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

  // ─── Report Bottom Sheet ──────────────────────────────────────────────────

  void _showReportSheet(BuildContext context, String targetName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF161524),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top drag handle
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
              const SizedBox(height: 20),

              // Title: What would you like to report?
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'What would you like to report?',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto',
                  ),
                ),
              ),
              const SizedBox(height: 14),

              _buildReportOption(ctx, 'Avatar'),
              _buildReportOption(ctx, 'Username'),
              _buildReportOption(ctx, 'Profile description'),
              _buildReportOption(ctx, 'Live stream content'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportOption(BuildContext ctx, String option) {
    return TapBounce(
      onTap: () {
        Navigator.of(ctx).pop();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                option,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withValues(alpha: 0.60),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  // ─── Pinned Bottom Action Bar (Message Me + Rose) ─────────────────────────

  Widget _buildBottomActionBar() {
    return Row(
      children: [
        // Left: Message Me Pill Button (borderless and glassy touch)
        Expanded(
          child: TapBounce(
            onTap: widget.onOpenMessage,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0.22),
                        Colors.white.withValues(alpha: 0.10),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.22),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      LiveCommentIcon(
                        size: 20,
                        color: Colors.white,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Message Me',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Roboto',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Right: Rose Button (placed freely without background)
        TapBounce(
          onTap: widget.onSendRose,
          child: const SizedBox(
            width: 52,
            height: 52,
            child: Center(
              child: Text(
                '🌹',
                style: TextStyle(fontSize: 28),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
