import 'package:video_player/video_player.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:ui';
import '../../profile/data/blocked_users_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/tap_bounce.dart';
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
  final Set<int> _unlockedPosts = {};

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
      asset: 'assets/images/live/live_host_01.jpg',
      title: 'Exclusive VIP Beach Shoot 💎',
      isExclusive: true,
      price: 899,
    ),
    CreatorMediaItem(
      id: 'm11',
      type: CreatorMediaType.video,
      asset: 'assets/images/live/live_host_02.jpg',
      duration: '1:45',
      title: 'Acoustic Backstage Rehearsal 🎸',
      isExclusive: true,
      price: 399,
    ),
    CreatorMediaItem(
      id: 'm12',
      type: CreatorMediaType.photo,
      asset: 'assets/images/live/live_host_03.jpg',
      title: 'Exclusive Fan Appreciation Pic 💝',
      isExclusive: true,
      price: 199,
    ),
    CreatorMediaItem(
      id: 'm13',
      type: CreatorMediaType.video,
      asset: 'assets/images/live/live_host_04.jpg',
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

  // Sample locked posts matching the exact reference text and prices
  final List<({String countText, int price, String caption, int likes, int comments, String asset})>
      _posts = [
    (
      countText: '1 PIC',
      price: 899,
      caption: 'This cool time))',
      likes: 0,
      comments: 0,
      asset: 'assets/images/live/live_host_01.jpg',
    ),
    (
      countText: '1 PIC',
      price: 399,
      caption: 'This broken time',
      likes: 0,
      comments: 0,
      asset: 'assets/images/live/live_host_02.jpg',
    ),
    (
      countText: '1 PIC',
      price: 199,
      caption: 'This only for u))',
      likes: 0,
      comments: 0,
      asset: 'assets/images/live/live_host_03.jpg',
    ),
    (
      countText: '1 PIC',
      price: 799,
      caption: 'This test of ur competention ;)',
      likes: 0,
      comments: 0,
      asset: 'assets/images/live/live_host_04.jpg',
    ),
  ];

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

  void _handleUnlock(int index, int price) {
    if (_unlockedPosts.contains(index)) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: const [
            Text('🪙', style: TextStyle(fontSize: 22)),
            SizedBox(width: 8),
            Text(
              'Unlock Exclusive Post',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'Outfit',
              ),
            ),
          ],
        ),
        content: Text(
          'Unlock this post for $price coins and enjoy full resolution media.',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 14,
            fontFamily: 'Outfit',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontFamily: 'Outfit',
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                setState(() {
                  _unlockedPosts.add(index);
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Unlocked for $price coins! Enjoy the post.'),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: const Color(0xFFFA22CC),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('Confirm', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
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
                          // Left: Back button to close popup (responsive, generous touch target)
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

                          // Center: Tap to Join (dead center, clean white text with drop shadow)
                          Center(
                            child: TapBounce(
                              onTap: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Requesting to join live...'),
                                    behavior: SnackBarBehavior.floating,
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                child: const Text(
                                  'Tap to Join',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'Outfit',
                                    letterSpacing: 0.3,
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
                          ),

                          // Right: Share (➦) and More (⋮) (clean, perfectly aligned)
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
                                  onTap: () => _showCreatorMoreMenu(context, displayName, handle),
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

                                        // Expanded Header (Uploaded Reference top bar: @Jenni-26 ··· ✕)
                                        if (expandProgress > 0.2)
                                          Opacity(
                                            opacity: ((expandProgress - 0.2) / 0.8)
                                                .clamp(0.0, 1.0),
                                            child: _buildReferenceTopBar(
                                              displayName: displayName,
                                              handle: handle,
                                            ),
                                          ),

                                        // Collapsed Profile Content (Image 1) - only in collapsed state
                                        if (expandProgress < 0.7)
                                          Opacity(
                                            opacity: (1.0 - (expandProgress / 0.7))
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

                                        // Tabs (Uploaded Reference: All | Videos | Exclusive)
                                        if (expandProgress > 0.2)
                                          Opacity(
                                            opacity: ((expandProgress - 0.2) / 0.8)
                                                .clamp(0.0, 1.0),
                                            child: _buildReferenceTabsRow(),
                                          ),
                                      ],
                                    ),
                                  ),

                                  // 3-Column Grid of Media (Uploaded Reference)
                                  if (expandProgress > 0.2)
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
                    // Handle: @regine457
                    Text(
                      handle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Outfit',
                      ),
                    ),
                    const SizedBox(height: 2),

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
                              fontFamily: 'Outfit',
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
                    const SizedBox(height: 6),

                    // Blue pill badge: ★ Tango Artist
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
                              'Tango Artist',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Outfit',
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

              // Follow / Star Button (Perfect alignment & dimensions)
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
                                    fontFamily: 'Outfit',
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
          const SizedBox(height: 12),

          // Location
          Text(
            'Philippines',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85),
              fontSize: 14,
              fontWeight: FontWeight.w600,
              fontFamily: 'Outfit',
            ),
          ),
          const SizedBox(height: 6),

          // Bio / Description
          Text(
            '🎤 Some feelings sound better on guitar. 🎸\nLooking for honesty & consistency',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.95),
              fontSize: 13.5,
              height: 1.45,
              fontWeight: FontWeight.w400,
              fontFamily: 'Outfit',
            ),
          ),
          const SizedBox(height: 18),

          // 4 Stats row: Earned, Lives, Followers, Fans
          Row(
            children: [
              Expanded(child: _buildStatColumn('Earned', '💎 4.92M')),
              Expanded(child: _buildStatColumn('Lives', '1,905')),
              Expanded(child: _buildStatColumn('Followers', isFollowing ? '14.52K' : '14.51K')),
              Expanded(child: _buildStatColumn('Fans', '2')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.62),
            fontSize: 12,
            fontWeight: FontWeight.w500,
            fontFamily: 'Outfit',
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              fontFamily: 'Outfit',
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
            // Center: Creator Handle (@Jenni-26)
            Center(
              child: Text(
                handle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18.5,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Outfit',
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
                      if (widget.onClose != null) {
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
              icon: Icons.lock_outline_rounded,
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
    final activeColor = const Color(0xFFFA22CC);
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
              fontFamily: 'Outfit',
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Uploaded Reference 3-Column Media Grid Tile ──────────────────────────

  Widget _buildMediaGridTile(CreatorMediaItem item, String handle) {
    final isUnlocked = !item.isExclusive || _unlockedPosts.contains(item.id.hashCode);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (item.isExclusive && !isUnlocked) {
          _handleUnlockMedia(item);
        } else if (item.type == CreatorMediaType.video) {
          _openVideoViewer(context, item, handle);
        } else {
          _openPhotoViewer(context, item, handle);
        }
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

          // For video items that don't have burned-in overlay (exclusive videos)
          if (item.type == CreatorMediaType.video && item.isExclusive) ...[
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
                      fontFamily: 'Outfit',
                    ),
                  ),
                ),
              ),
          ],

          // Exclusive Locked Overlay
          if (item.isExclusive && !isUnlocked)
            ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.45),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.lock_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFA22CC),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('🪙', style: TextStyle(fontSize: 10)),
                              const SizedBox(width: 3),
                              Text(
                                '${item.price}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'Outfit',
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
            ),
        ],
      ),
    );
  }

  void _handleUnlockMedia(CreatorMediaItem item) {
    final key = item.id.hashCode;
    if (_unlockedPosts.contains(key)) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1A2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: const [
            Text('🪙', style: TextStyle(fontSize: 22)),
            SizedBox(width: 8),
            Text(
              'Unlock Exclusive Post',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'Outfit',
              ),
            ),
          ],
        ),
        content: Text(
          'Unlock "${item.title}" for ${item.price} coins and enjoy full resolution media.',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.8),
            fontSize: 14,
            fontFamily: 'Outfit',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontFamily: 'Outfit',
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                setState(() {
                  _unlockedPosts.add(key);
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Unlocked for ${item.price} coins! Enjoy.'),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: const Color(0xFFFA22CC),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('Confirm', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  void _openPhotoViewer(BuildContext context, CreatorMediaItem item, String handle) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _PhotoViewerDialog(
          item: item,
          handle: handle,
          onShare: _handleShare,
          onSendGift: widget.onSendRose,
        ),
      ),
    );
  }

  void _openVideoViewer(BuildContext context, CreatorMediaItem item, String handle) {
    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _VideoViewerDialog(
          item: item,
          handle: handle,
          onShare: _handleShare,
          onSendGift: widget.onSendRose,
        ),
      ),
    );
  }

  // ─── 3 Dots Menu: Creator Options (Reference Image 1) ───────────────────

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

              // Centered creator handle (e.g., @Jenni-26)
              Center(
                child: Text(
                  handle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Outfit',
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

              // 1. Make Admin (White icon & white text)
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$handle is now an admin of this live stream.'),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: const Color(0xFF161524),
                    ),
                  );
                },
              ),

              // 2. Block (Red icon & red text)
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

              // 3. Mute (White icon & white text)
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

              // 4. Kick Out (Red icon & red text)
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

              // 5. Report (Red icon & red text)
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
                  fontFamily: 'Outfit',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Block Confirmation Bottom Sheet (Reference Image 2) ──────────────────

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
                  fontFamily: 'Outfit',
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
                  fontFamily: 'Outfit',
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 26),

              // Bullet 1: You can no longer access blocked user's content.
              _buildBlockBullet(
                icon: Icons.block_rounded,
                text: "You can no longer access blocked user's content.",
              ),
              const SizedBox(height: 16),

              // Bullet 2: You can unblock user at any time.
              _buildBlockBullet(
                icon: Icons.settings_outlined,
                text: 'You can unblock user at any time.',
              ),
              const SizedBox(height: 16),

              // Bullet 3: All new or future accounts by user will be blocked.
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
                      avatarAsset: widget.room.avatarAsset,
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
                      fontFamily: 'Outfit',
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
                      fontFamily: 'Outfit',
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
              fontFamily: 'Outfit',
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }

  // ─── Report Bottom Sheet (Reference Image 3) ──────────────────────────────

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
                    fontFamily: 'Outfit',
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
                  fontFamily: 'Outfit',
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
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Message Me',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Outfit',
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

        // Right: Rose Circular Button (borderless and glassy touch)
        TapBounce(
          onTap: widget.onSendRose,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                width: 52,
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
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    '🌹',
                    style: TextStyle(fontSize: 24),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PhotoViewerDialog extends StatefulWidget {
  final CreatorMediaItem item;
  final String handle;
  final VoidCallback onShare;
  final VoidCallback onSendGift;

  const _PhotoViewerDialog({
    required this.item,
    required this.handle,
    required this.onShare,
    required this.onSendGift,
  });

  @override
  State<_PhotoViewerDialog> createState() => _PhotoViewerDialogState();
}

class _PhotoViewerDialogState extends State<_PhotoViewerDialog> {
  bool _isLiked = false;
  int _likes = 248;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Centered Image with InteractiveViewer for zoom
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 3.5,
                child: Image.asset(
                  widget.item.asset,
                  fit: BoxFit.contain,
                ),
              ),
            ),

            // Top Bar: Back / Close, Creator Handle, Share
            Positioned(
              top: 8,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  TapBounce(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, color: Colors.white, size: 24),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.handle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Outfit',
                      ),
                    ),
                  ),
                  TapBounce(
                    onTap: widget.onShare,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: Transform.flip(
                        flipX: true,
                        child: const Icon(Icons.reply_rounded, color: Colors.white, size: 22),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom Bar: Caption, Likes, Gift
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.item.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          fontFamily: 'Outfit',
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 12),
                    TapBounce(
                      onTap: () {
                        setState(() {
                          _isLiked = !_isLiked;
                          _likes += _isLiked ? 1 : -1;
                        });
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            color: _isLiked ? const Color(0xFFFA22CC) : Colors.white,
                            size: 22,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$_likes',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Outfit',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    TapBounce(
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.onSendGift();
                      },
                      child: const Text('🌹', style: TextStyle(fontSize: 22)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoViewerDialog extends StatefulWidget {
  final CreatorMediaItem item;
  final String handle;
  final VoidCallback onShare;
  final VoidCallback onSendGift;

  const _VideoViewerDialog({
    required this.item,
    required this.handle,
    required this.onShare,
    required this.onSendGift,
  });

  @override
  State<_VideoViewerDialog> createState() => _VideoViewerDialogState();
}

class _VideoViewerDialogState extends State<_VideoViewerDialog> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _isPlaying = true;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      final ctrl = VideoPlayerController.asset('assets/videos/live_demo.mp4');
      _controller = ctrl;
      await ctrl.initialize();
      if (!mounted) return;
      await ctrl.setLooping(true);
      await ctrl.play();
      setState(() {
        _initialized = true;
      });
    } catch (e) {
      debugPrint('Video error: $e');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    if (_controller == null || !_initialized) return;
    setState(() {
      if (_controller!.value.isPlaying) {
        _controller!.pause();
        _isPlaying = false;
      } else {
        _controller!.play();
        _isPlaying = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Video / Thumbnail Center
            Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _togglePlayPause,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_initialized && _controller != null)
                      AspectRatio(
                        aspectRatio: _controller!.value.aspectRatio,
                        child: VideoPlayer(_controller!),
                      )
                    else
                      Image.asset(
                        widget.item.asset,
                        fit: BoxFit.contain,
                      ),
                    if (!_isPlaying)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 44,
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // Top Bar: Back / Close, Creator Handle, Share
            Positioned(
              top: 8,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  TapBounce(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, color: Colors.white, size: 24),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.handle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Outfit',
                      ),
                    ),
                  ),
                  TapBounce(
                    onTap: widget.onShare,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        shape: BoxShape.circle,
                      ),
                      child: Transform.flip(
                        flipX: true,
                        child: const Icon(Icons.reply_rounded, color: Colors.white, size: 22),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom Bar: Title & Duration
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.item.title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Outfit',
                            ),
                          ),
                          if (widget.item.duration != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              'Duration: ${widget.item.duration}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 12,
                                fontFamily: 'Outfit',
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    TapBounce(
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.onSendGift();
                      },
                      child: const Text('🌹', style: TextStyle(fontSize: 22)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
