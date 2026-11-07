import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/tap_bounce.dart';
import '../../social/presentation/social_providers.dart';

class LiveViewerItem {
  final String id;
  final String name;
  final String avatarAsset;
  final bool initialFollowed;

  const LiveViewerItem({
    required this.id,
    required this.name,
    required this.avatarAsset,
    this.initialFollowed = false,
  });
}

class GiftersViewersSheet extends ConsumerStatefulWidget {
  final Duration duration;
  final int viewersCount;
  final int diamondsCount;
  final int giftersCount;
  final int initialTab;

  const GiftersViewersSheet({
    super.key,
    this.duration = Duration.zero,
    this.viewersCount = 0,
    this.diamondsCount = 0,
    this.giftersCount = 0,
    this.initialTab = 0,
  });

  @override
  ConsumerState<GiftersViewersSheet> createState() => _GiftersViewersSheetState();
}

class _GiftersViewersSheetState extends ConsumerState<GiftersViewersSheet>
    with SingleTickerProviderStateMixin {
  static const List<LiveViewerItem> _defaultViewers = [
    LiveViewerItem(
      id: 'viewer_varun',
      name: 'Varun Kumar',
      avatarAsset: 'assets/images/live/avatar_paul.jpg',
      initialFollowed: true,
    ),
    LiveViewerItem(
      id: 'viewer_sofia',
      name: 'Sofia Garcia',
      avatarAsset: 'assets/images/live/avatar_diana.jpg',
    ),
    LiveViewerItem(
      id: 'viewer_abod',
      name: 'ABOD😎',
      avatarAsset: 'assets/images/live/live_host_02.jpg',
    ),
    LiveViewerItem(
      id: 'viewer_blondie',
      name: '🥰Blondie🥰',
      avatarAsset: 'assets/images/live/live_host_03.jpg',
    ),
    LiveViewerItem(
      id: 'viewer_rahul',
      name: 'Rahul Sharma💫',
      avatarAsset: 'assets/images/live/live_host_04.jpg',
    ),
    LiveViewerItem(
      id: 'viewer_viktor',
      name: 'Viktor BoY',
      avatarAsset: 'assets/images/live/live_host_05.jpg',
    ),
    LiveViewerItem(
      id: 'viewer_jessica',
      name: 'Jessica the Queen💫😍',
      avatarAsset: 'assets/images/live/live_host_06.jpg',
    ),
    LiveViewerItem(
      id: 'viewer_zahra',
      name: '💜Zahra BinAli💜',
      avatarAsset: 'assets/images/live/creator_media_02.jpg',
    ),
    LiveViewerItem(
      id: 'viewer_iai',
      name: 'iai search loaded',
      avatarAsset: 'assets/images/live/creator_media_03.jpg',
    ),
    LiveViewerItem(
      id: 'viewer_elena',
      name: 'Elena Rostova',
      avatarAsset: 'assets/images/live/creator_media_04.jpg',
    ),
    LiveViewerItem(
      id: 'viewer_lucas',
      name: 'Lucas Silva',
      avatarAsset: 'assets/images/live/creator_media_05.jpg',
    ),
    LiveViewerItem(
      id: 'viewer_chloe',
      name: 'Chloe Martin',
      avatarAsset: 'assets/images/live/creator_media_06.jpg',
    ),
  ];

  final Map<String, bool> _localFollowed = {};
  late int _selectedTab;
  late AnimationController _slideController;
  double _dragOffset = 0.0;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    try {
      final currentMap = ref.read(followingMapProvider);
      for (final v in _defaultViewers) {
        if (currentMap.containsKey(v.id)) {
          _localFollowed[v.id] = currentMap[v.id]!;
        } else {
          _localFollowed[v.id] = v.initialFollowed;
        }
      }
    } catch (_) {
      for (final v in _defaultViewers) {
        _localFollowed[v.id] = v.initialFollowed;
      }
    }
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    if (_isDismissing) return;
    final delta = details.primaryDelta ?? 0;
    if (delta > 0 || _dragOffset > 0) {
      setState(() {
        _dragOffset = (_dragOffset + delta).clamp(0.0, 1000.0);
      });
    }
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (_isDismissing) return;
    final velocity = details.primaryVelocity ?? 0;
    final sheetWidth = MediaQuery.of(context).size.width * 0.84;

    if (velocity > 250 || _dragOffset > sheetWidth * 0.28) {
      _dismissWithAnimation(sheetWidth);
    } else if (_dragOffset > 0) {
      _snapBackAnimation();
    }
  }

  void _dismissWithAnimation(double targetWidth) {
    _isDismissing = true;
    final start = _dragOffset;
    final end = targetWidth;
    final anim = Tween<double>(begin: start, end: end).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );

    _slideController.reset();
    void listener() {
      if (mounted) {
        setState(() {
          _dragOffset = anim.value;
        });
      }
    }

    anim.addListener(listener);
    _slideController.forward().then((_) {
      anim.removeListener(listener);
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
  }

  void _snapBackAnimation() {
    final start = _dragOffset;
    final anim = Tween<double>(begin: start, end: 0.0).animate(
      CurvedAnimation(parent: _slideController, curve: Curves.easeOutCubic),
    );

    _slideController.reset();
    void listener() {
      if (mounted) {
        setState(() {
          _dragOffset = anim.value;
        });
      }
    }

    anim.addListener(listener);
    _slideController.forward().then((_) {
      anim.removeListener(listener);
      if (mounted) {
        setState(() {
          _dragOffset = 0.0;
        });
      }
    });
  }

  Future<void> _handleFollowTap(LiveViewerItem viewer) async {
    Map<String, bool> followingMap = const {};
    try {
      followingMap = ref.read(followingMapProvider);
    } catch (_) {}
    final currentlyFollowed = _localFollowed[viewer.id] ??
        followingMap[viewer.id] ??
        viewer.initialFollowed;

    if (!currentlyFollowed) {
      _setFollowState(viewer.id, true);
    } else {
      final shouldUnfollow = await _showUnfollowConfirmation(viewer);
      if (shouldUnfollow == true) {
        _setFollowState(viewer.id, false);
      }
    }
  }

  void _setFollowState(String id, bool nextState) {
    if (!mounted) return;
    setState(() {
      _localFollowed[id] = nextState;
    });
    try {
      ref.read(followingMapProvider.notifier).seedStatus(id, nextState);
      if (!id.startsWith('viewer_')) {
        unawaited(
          nextState
              ? ref.read(socialRepositoryProvider).follow(id)
              : ref.read(socialRepositoryProvider).unfollow(id),
        );
      }
    } catch (_) {}
  }

  Future<bool?> _showUnfollowConfirmation(LiveViewerItem viewer) {
    return showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          decoration: BoxDecoration(
            color: const Color(0xFF1B1B1D),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 66,
                height: 66,
                padding: const EdgeInsets.all(2.5),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: ClipOval(
                  child: Image.asset(
                    viewer.avatarAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: const Color(0xFF2C2C2E),
                      child: Center(
                        child: Text(
                          viewer.name.isNotEmpty
                              ? viewer.name.characters.first.toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Unfollow ${viewer.name}?',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18.5,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Are you sure you want to unfollow this viewer?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontSize: 14,
                  height: 1.35,
                  fontFamily: 'Roboto',
                ),
              ),
              const SizedBox(height: 24),
              TapBounce(
                onTap: () => Navigator.of(dialogCtx).pop(true),
                child: Container(
                  height: 48,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFA22CC).withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Unfollow',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto',
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TapBounce(
                onTap: () => Navigator.of(dialogCtx).pop(false),
                child: Container(
                  height: 48,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF262628),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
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

  @override
  Widget build(BuildContext context) {
    Map<String, bool> followingMap = const {};
    try {
      followingMap = ref.watch(followingMapProvider);
    } catch (_) {}

    final topInset = MediaQuery.of(context).padding.top;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return GestureDetector(
      onHorizontalDragUpdate: _onHorizontalDragUpdate,
      onHorizontalDragEnd: _onHorizontalDragEnd,
      behavior: HitTestBehavior.translucent,
      child: Transform.translate(
        offset: Offset(_dragOffset, 0),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: const Color(0xFF0F0E13),
          child: SafeArea(
            top: false,
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, topInset + 6, 16, bottomInset + 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Bar with Close button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TapBounce(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),

                  // Tabs Row: Gifters and Viewers | Statistics
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _selectedTab = 0),
                          child: Text(
                            'Gifters and Viewers',
                            style: TextStyle(
                              color: _selectedTab == 0 ? Colors.white : Colors.white54,
                              fontSize: 16,
                              fontWeight:
                                  _selectedTab == 0 ? FontWeight.bold : FontWeight.w500,
                              fontFamily: 'Roboto',
                            ),
                          ),
                        ),
                        const SizedBox(width: 24),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _selectedTab = 1),
                          child: Text(
                            'Statistics',
                            style: TextStyle(
                              color: _selectedTab == 1 ? Colors.white : Colors.white54,
                              fontSize: 16,
                              fontWeight:
                                  _selectedTab == 1 ? FontWeight.bold : FontWeight.w500,
                              fontFamily: 'Roboto',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Tab Content
                  Expanded(
                    child: _selectedTab == 0
                        ? _buildGiftersAndViewersContent(followingMap)
                        : _buildStatisticsContent(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGiftersAndViewersContent(Map<String, bool> followingMap) {
    final viewers = widget.viewersCount <= 1 ? <LiveViewerItem>[] : _defaultViewers;

    if (viewers.isEmpty) {
      return const Center(
        child: Text(
          'There are no viewers in this stream',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white54,
            fontSize: 14.5,
            fontFamily: 'Roboto',
          ),
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: viewers.length,
      itemBuilder: (context, index) {
        final viewer = viewers[index];
        final isFollowed = _localFollowed[viewer.id] ??
            followingMap[viewer.id] ??
            viewer.initialFollowed;

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.5),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF2C2C2E),
                ),
                child: ClipOval(
                  child: Image.asset(
                    viewer.avatarAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Center(
                      child: Text(
                        viewer.name.isNotEmpty
                            ? viewer.name.characters.first.toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  viewer.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -0.1,
                    fontFamily: 'Roboto',
                  ),
                ),
              ),
              const SizedBox(width: 12),
              TapBounce(
                onTap: () => _handleFollowTap(viewer),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                  child: Center(
                    child: isFollowed
                        ? const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 19,
                          )
                        : const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 21,
                          ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatisticsContent() {
    final formattedTime = _formatDuration(widget.duration);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          // Banner card with festive confetti background matching reference
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 150,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/live/stats_confetti_banner.png',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF131D45), Color(0xFF1B143A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 1. Time
          _buildStatCard(
            icon: Icons.access_time_rounded,
            title: 'Time',
            primaryValue: formattedTime,
          ),

          // 2. Gifters and Viewers
          _buildStatCard(
            icon: Icons.card_giftcard_rounded,
            title: 'Gifters and Viewers',
            subtitle: 'In stream',
            primaryValue: widget.giftersCount > 0 ? '${widget.giftersCount}' : '25',
            secondaryValue: widget.viewersCount > 0 ? '${widget.viewersCount}' : '1234',
          ),

          // 3. Diamonds
          _buildStatCard(
            icon: Icons.diamond_outlined,
            title: 'Diamonds',
            subtitle: 'To cash out',
            primaryValue: '+${widget.diamondsCount}',
            secondaryValue: '${widget.diamondsCount}',
          ),

          // 4. Followers
          _buildStatCard(
            icon: Icons.person_add_alt_1_rounded,
            title: 'Followers',
            subtitle: 'Total',
            primaryValue: '+0',
            secondaryValue: '1',
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration d) {
    if (d == Duration.zero) {
      return '00:09:50';
    }
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    String? subtitle,
    required String primaryValue,
    String? secondaryValue,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E22),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Roboto',
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 12,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                primaryValue,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Roboto',
                ),
              ),
              if (secondaryValue != null) ...[
                const SizedBox(height: 2),
                Text(
                  secondaryValue,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 12,
                    fontFamily: 'Roboto',
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
