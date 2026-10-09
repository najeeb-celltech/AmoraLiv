import 'dart:io';
import 'dart:ui' show ImageFilter, lerpDouble;

import '../../../core/widgets/amoraliv_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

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
    extends ConsumerState<LiveCreatorProfileSheet>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late ScrollController _postsScrollController;
  late AnimationController _slideController;
  late Animation<double> _slideAnimation;
  bool _isScrolledUp = false;
  bool? _localFollowing;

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
    if (_tabController.index == 1) {
      return _mediaItems.where((m) => m.type == CreatorMediaType.video).toList();
    } else if (_tabController.index == 2) {
      return _mediaItems.where((m) => m.isExclusive).toList();
    } else {
      return _mediaItems;
    }
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _postsScrollController = ScrollController();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _slideAnimation = _slideController;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _postsScrollController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  void _slideUp() {
    if (mounted) {
      if (!_isScrolledUp) {
        setState(() => _isScrolledUp = true);
      }
      _slideController.animateTo(
        1.0,
        duration: const Duration(milliseconds: 380),
        curve: const Cubic(0.16, 1.0, 0.3, 1.0),
      );
    }
  }

  void _slideDown() {
    if (mounted) {
      if (_postsScrollController.hasClients &&
          _postsScrollController.offset > 0) {
        _postsScrollController.jumpTo(0);
      }
      _slideController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 340),
        curve: const Cubic(0.16, 1.0, 0.3, 1.0),
      ).then((_) {
        if (mounted && _isScrolledUp) {
          setState(() => _isScrolledUp = false);
        }
      });
    }
  }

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

    final mediaQuery = MediaQuery.of(context);
    final statusBarHeight = widget.topPadding ??
        (mediaQuery.viewPadding.top > 0
            ? mediaQuery.viewPadding.top
            : mediaQuery.padding.top);
    final safeTop = statusBarHeight > 0 ? statusBarHeight : 24.0;

    return PopScope(
      canPop: !_isScrolledUp,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isScrolledUp) {
          _slideDown();
        }
      },
      child: SizedBox(
        height: mediaQuery.size.height,
        child: ClipRect(
          child: AnimatedBuilder(
            animation: _slideAnimation,
            builder: (context, _) {
              return CustomMultiChildLayout(
                delegate: _ProfileLayoutDelegate(
                  progress: _slideAnimation.value,
                ),
                children: [
                  // SECTION 1: Profile Overview (Stationary)
                  LayoutId(
                    id: _ProfileSlot.overview,
                    child: IgnorePointer(
                      ignoring: _isScrolledUp && _slideAnimation.value > 0.8,
                      child: _buildSection1Overview(
                        context: context,
                        displayName: displayName,
                        handle: handle,
                        isFollowing: isFollowing,
                        safeTop: safeTop,
                      ),
                    ),
                  ),

                  // SECTION 2: Posts & Exclusive Section (Slides up smoothly)
                  LayoutId(
                    id: _ProfileSlot.posts,
                    child: _buildSection2PostsAndMoments(
                      context: context,
                      displayName: displayName,
                      handle: handle,
                      safeTop: safeTop,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // ─── Section 1: Profile Overview ──────────────────────────────────────────

  Widget _buildSection1Overview({
    required BuildContext context,
    required String displayName,
    required String handle,
    required bool isFollowing,
    required double safeTop,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: (details) {
        if (!_isScrolledUp) {
          final screenHeight = MediaQuery.sizeOf(context).height;
          final dragDistance = (screenHeight * 0.55).clamp(200.0, 600.0);
          final delta = -details.primaryDelta! / dragDistance;
          _slideController.value =
              (_slideController.value + delta).clamp(0.0, 1.0);
        }
      },
      onVerticalDragEnd: (details) {
        if (!_isScrolledUp) {
          final velocity = details.primaryVelocity ?? 0.0;
          if (velocity < -200 || _slideController.value > 0.28) {
            _slideUp();
          } else {
            _slideDown();
          }
        }
      },
      child: Stack(
        children: [
          // Ambient Cover Image / Hero Background filling full height
          Positioned.fill(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _buildCoverImage(
                  widget.room.avatarAsset,
                  widget.room.assetFallback,
                ),
                // Smooth gradient blending down into scaffold background #101014
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.60),
                          Colors.black.withValues(alpha: 0.10),
                          const Color(0xFF101014).withValues(alpha: 0.88),
                          const Color(0xFF101014),
                        ],
                        stops: const [0.0, 0.26, 0.56, 0.82],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Foreground content inside SafeArea
          SafeArea(
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header Bar (← [Spacer] ➦ ⋮) - Clean, aligned, no Tap to Join
                _buildSection1TopBar(safeTop, displayName, handle),

                // Responsive spacing pushing profile content down further
                SizedBox(
                  height: (MediaQuery.sizeOf(context).height * 0.28)
                      .clamp(185.0, 260.0),
                ),

                // Creator Profile Details - Perfectly aligned matching MyProfileScreen
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Handle with dropdown chevron
                      if (_slideController.value < 0.5)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              handle,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Roboto',
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: Colors.white.withValues(alpha: 0.85),
                              size: 18,
                            ),
                          ],
                        ),

                      const SizedBox(height: 4),

                      // Display Name + Pink verified burst checkmark
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '🎀 $displayName 🎸',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Roboto',
                                letterSpacing: -0.3,
                              ),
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E88E5),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(
                              Icons.star_rounded,
                              color: Colors.white,
                              size: 13,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Tango Artist',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Roboto',
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Location: Philippines
                      Text(
                        'Philippines',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Roboto',
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Bio Description
                      Text(
                        '🎤 Some feelings sound better on guitar. 🎸\nLooking for honesty & consistency',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.90),
                          fontSize: 13.5,
                          height: 1.4,
                          fontWeight: FontWeight.w400,
                          fontFamily: 'Roboto',
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Stats Row: Earned, Lives, Followers, Fans
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatCol('Earned', '💎 4.92M'),
                          ),
                          Expanded(
                            child: _buildStatCol('Lives', '1,905'),
                          ),
                          Expanded(
                            child: _buildStatCol(
                              'Followers',
                              isFollowing ? '14.52K' : '14.51K',
                            ),
                          ),
                          Expanded(
                            child: _buildStatCol('Fans', '2'),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // Action Buttons Row: Follow, Message Me, Rose
                      _buildActionsRow(isFollowing),
                    ],
                  ),
                ),

                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection1TopBar(
    double safeTop,
    String displayName,
    String handle,
  ) {
    return Padding(
      padding: EdgeInsets.only(
        top: safeTop,
        left: 8,
        right: 8,
        bottom: 2,
      ),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            // Left: Back button to close popup
            TapBounce(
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
                      color: Colors.black54,
                      blurRadius: 10,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),

            const Spacer(),

            // Right: Share (➦) and More (⋮)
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
                        color: Colors.black54,
                        blurRadius: 10,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            TapBounce(
              onTap: () =>
                  _showCreatorMoreMenu(context, displayName, handle),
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
                      color: Colors.black54,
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
    );
  }

  Widget _buildStatCol(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.70),
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            fontFamily: 'Roboto',
          ),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
              fontFamily: 'Roboto',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionsRow(bool isFollowing) {
    return Row(
      children: [
        // Follow / Star Button
        Expanded(
          flex: isFollowing ? 2 : 3,
          child: TapBounce(
            onTap: () {
              if (isFollowing) {
                Navigator.of(context).pop();
                widget.onOpenBecomeAFan?.call();
              } else {
                _toggleFollow(isFollowing);
              }
            },
            child: Container(
              height: 48,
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
              child: Center(
                child: isFollowing
                    ? const Icon(
                        Icons.favorite_rounded,
                        key: ValueKey('star'),
                        color: Colors.white,
                        size: 24,
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: const [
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

        const SizedBox(width: 10),

        // Message Me Button (Glassy transparent box, no border)
        Expanded(
          flex: 3,
          child: TapBounce(
            onTap: widget.onOpenMessage,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      LiveCommentIcon(
                        color: Colors.white,
                        size: 17,
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Message Me',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 10),

        // Rose Button (Clean icon with no round background)
        TapBounce(
          onTap: widget.onSendRose,
          child: const SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Text(
                '🌹',
                style: TextStyle(fontSize: 26),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Section 2: Posts & Exclusive View ───────────────────────────────────

  Widget _buildSection2PostsAndMoments({
    required BuildContext context,
    required String displayName,
    required String handle,
    required double safeTop,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: (details) {
        final screenHeight = MediaQuery.sizeOf(context).height;
        final dragDistance = (screenHeight * 0.55).clamp(200.0, 600.0);
        final delta = -details.primaryDelta! / dragDistance;

        if (!_isScrolledUp) {
          _slideController.value =
              (_slideController.value + delta).clamp(0.0, 1.0);
        } else {
          // When swiped up and user drags down from header bar, tab bar, or top of section 2
          final canDragDown = !_postsScrollController.hasClients ||
              _postsScrollController.offset <= 0;
          if (canDragDown && details.primaryDelta! > 0) {
            _slideController.value =
                (_slideController.value + delta).clamp(0.0, 1.0);
          } else if (_slideController.value < 1.0) {
            _slideController.value =
                (_slideController.value + delta).clamp(0.0, 1.0);
          }
        }
      },
      onVerticalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0.0;
        if (!_isScrolledUp) {
          if (velocity < -200 || _slideController.value > 0.28) {
            _slideUp();
          } else {
            _slideDown();
          }
        } else {
          if (_slideController.value < 0.99) {
            if (velocity > 200 || _slideController.value < 0.72) {
              _slideDown();
            } else {
              _slideUp();
            }
          }
        }
      },
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF101014),
        ),
        child: Column(
          children: [
            // Expanded Header (@redge ··· ✕) - smoothly unfurls as sheet expands
            ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: const Cubic(0.16, 1.0, 0.3, 1.0).transform(
                  ((_slideController.value - 0.15) / 0.85).clamp(0.0, 1.0),
                ),
                child: Opacity(
                  opacity: ((_slideController.value - 0.25) / 0.75).clamp(0.0, 1.0),
                  child: _buildReferenceTopBar(
                    safeTop: safeTop,
                    displayName: displayName,
                    handle: handle,
                  ),
                ),
              ),
            ),

            // Tab bar (All | Videos | Exclusive)
            Container(
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: Color(0xFF26262B),
                    width: 1,
                  ),
                ),
              ),
              child: TabBar(
                controller: _tabController,
                onTap: (index) {
                  if (!_isScrolledUp) _slideUp();
                },
                dividerColor: Colors.transparent,
                indicatorColor: const Color(0xFFFA22CC),
                indicatorWeight: 3,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white.withValues(alpha: 0.5),
                labelStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Roboto',
                ),
                tabs: const [
                  Tab(text: 'All'),
                  Tab(text: 'Videos'),
                  Tab(text: 'Exclusive'),
                ],
              ),
            ),

            // 3-Column GridView with SliverGrid
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (!_isScrolledUp) return false;

                  if (notification is OverscrollNotification &&
                      notification.overscroll < 0) {
                    final screenHeight = MediaQuery.sizeOf(context).height;
                    final dragDistance = (screenHeight * 0.55).clamp(200.0, 600.0);
                    final delta = notification.overscroll / dragDistance;
                    _slideController.value =
                        (_slideController.value + delta).clamp(0.0, 1.0);
                    if (notification.overscroll < -12) {
                      _slideDown();
                    }
                    return true;
                  }

                  if (notification is ScrollUpdateNotification &&
                      notification.metrics.pixels <= 0 &&
                      (notification.scrollDelta ?? 0) < 0) {
                    final screenHeight = MediaQuery.sizeOf(context).height;
                    final dragDistance = (screenHeight * 0.55).clamp(200.0, 600.0);
                    final delta = (notification.scrollDelta ?? 0) / dragDistance;
                    _slideController.value =
                        (_slideController.value + delta).clamp(0.0, 1.0);
                    if ((notification.scrollDelta ?? 0) < -12) {
                      _slideDown();
                    }
                    return true;
                  }

                  if (notification is ScrollEndNotification) {
                    if (_slideController.value < 0.99) {
                      final velocity =
                          notification.dragDetails?.primaryVelocity ?? 0.0;
                      if (velocity > 200 || _slideController.value < 0.72) {
                        _slideDown();
                      } else {
                        _slideUp();
                      }
                      return true;
                    }
                  }
                  return false;
                },
                child: CustomScrollView(
                  controller: _postsScrollController,
                  physics: _isScrolledUp
                      ? const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics())
                      : const NeverScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.only(
                        top: 4,
                        bottom: MediaQuery.paddingOf(context).bottom + 24,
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
                            return _buildMediaGridTile(items[index], handle);
                          },
                          childCount: _displayedItems.length,
                        ),
                      ),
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

  Widget _buildReferenceTopBar({
    required double safeTop,
    required String displayName,
    required String handle,
  }) {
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
            // Center: Creator Handle (@redge)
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
                    onTap: () =>
                        _showCreatorMoreMenu(context, displayName, handle),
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
                    onTap: _slideDown,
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

  // ─── 3-Column Media Grid Tile ─────────────────────────────────────────────

  Widget _buildMediaGridTile(CreatorMediaItem item, String handle) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openPostViewer(context, item),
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

          // Video indicator badge
          if (item.type == CreatorMediaType.video) ...[
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.9),
                    width: 1.3,
                  ),
                  color: Colors.black.withValues(alpha: 0.35),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.70),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15),
                      width: 0.6,
                    ),
                  ),
                  child: Text(
                    item.duration!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Roboto',
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  Widget _buildCoverImage(String? avatarAsset, String? assetFallback) {
    final asset = (avatarAsset != null && avatarAsset.isNotEmpty)
        ? avatarAsset
        : ((assetFallback != null && assetFallback.isNotEmpty)
            ? assetFallback
            : 'assets/images/live/live_host_01.jpg');

    if (asset.startsWith('assets/')) {
      return Image.asset(
        asset,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Image.asset(
          'assets/images/koala_profile_cover.jpg',
          fit: BoxFit.cover,
        ),
      );
    }
    if (asset.startsWith('/') || asset.contains(r':\')) {
      return Image.file(
        File(asset),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Image.asset(
          'assets/images/koala_profile_cover.jpg',
          fit: BoxFit.cover,
        ),
      );
    }
    return Image.asset(
      'assets/images/koala_profile_cover.jpg',
      fit: BoxFit.cover,
    );
  }


  void _openPostViewer(BuildContext context, CreatorMediaItem item) {
    final hostKey = widget.room.hostId.isNotEmpty
        ? widget.room.hostId
        : (widget.room.id.isNotEmpty ? widget.room.id : 'host');
    final followingMap = ref.read(followingMapProvider);
    final isFollowing =
        followingMap[hostKey] ?? _localFollowing ?? widget.isFollowing;

    final displayName = widget.room.hostName.trim().isNotEmpty
        ? widget.room.hostName.trim()
        : 'REDGE';
    final avatar = widget.room.hostAvatarFileId.isNotEmpty
        ? widget.room.hostAvatarFileId
        : (widget.room.avatarAsset ??
            widget.room.assetFallback ??
            'assets/images/live/live_host_01.jpg');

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

  // ─── 3 Dots Menu: Creator Options ────────────────────────────────────────

  void _showCreatorMoreMenu(
      BuildContext context, String displayName, String handle) {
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
                  _showMakeAdminConfirmationSheet(
                      context, displayName, handle);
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
                      content:
                          Text('$displayName has been muted in this room.'),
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
                      content: Text(
                          '$displayName was kicked out of this live stream.'),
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

  void _showMakeAdminConfirmationSheet(
    BuildContext context,
    String displayName,
    String handle,
  ) {
    final hostKey = widget.room.hostId.isNotEmpty
        ? widget.room.hostId
        : (widget.room.id.isNotEmpty ? widget.room.id : 'host_$displayName');

    final rawAvatar = widget.room.avatarAsset;
    final rawFallback = widget.room.assetFallback;
    final String avatar = (rawAvatar != null && rawAvatar.isNotEmpty)
        ? rawAvatar
        : ((rawFallback != null && rawFallback.isNotEmpty)
            ? rawFallback
            : 'assets/images/admin_1.png');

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
}

// ─── Profile Layout Delegate ────────────────────────────────────────────────

enum _ProfileSlot { overview, posts }

class _ProfileLayoutDelegate extends MultiChildLayoutDelegate {
  final double progress;

  _ProfileLayoutDelegate({required this.progress});

  @override
  void performLayout(Size size) {
    if (!hasChild(_ProfileSlot.overview) || !hasChild(_ProfileSlot.posts)) return;

    // 1. Layout Section 1 Overview
    final Size overviewSize = layoutChild(
      _ProfileSlot.overview,
      BoxConstraints.loose(size),
    );
    positionChild(_ProfileSlot.overview, Offset.zero);

    final restingTop = overviewSize.height;

    // 2. Interpolate current top position of Section 2
    final currentTop = lerpDouble(restingTop, 0.0, progress)!;

    // 3. Layout Section 2 Posts & Moments with fixed size so children don't relayout on each frame
    layoutChild(
      _ProfileSlot.posts,
      BoxConstraints.tightFor(
        width: size.width,
        height: size.height,
      ),
    );
    positionChild(_ProfileSlot.posts, Offset(0, currentTop));
  }

  @override
  bool shouldRelayout(covariant _ProfileLayoutDelegate oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
