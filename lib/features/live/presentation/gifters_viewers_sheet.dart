import 'dart:async';
import 'dart:ui';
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
  const GiftersViewersSheet({super.key});

  @override
  ConsumerState<GiftersViewersSheet> createState() => _GiftersViewersSheetState();
}

class _GiftersViewersSheetState extends ConsumerState<GiftersViewersSheet> {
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

  @override
  void initState() {
    super.initState();
    final currentMap = ref.read(followingMapProvider);
    for (final v in _defaultViewers) {
      if (currentMap.containsKey(v.id)) {
        _localFollowed[v.id] = currentMap[v.id]!;
      } else {
        _localFollowed[v.id] = v.initialFollowed;
      }
    }
  }

  Future<void> _handleFollowTap(LiveViewerItem viewer) async {
    final followingMap = ref.read(followingMapProvider);
    final currentlyFollowed = _localFollowed[viewer.id] ??
        followingMap[viewer.id] ??
        viewer.initialFollowed;

    if (!currentlyFollowed) {
      // Not following yet: directly follow!
      _setFollowState(viewer.id, true);
    } else {
      // Already following: show center popup to confirm unfollow!
      final shouldUnfollow = await _showUnfollowConfirmation(viewer);
      if (shouldUnfollow == true) {
        _setFollowState(viewer.id, false);
      }
    }
  }

  void _setFollowState(String id, bool nextState) {
    setState(() {
      _localFollowed[id] = nextState;
    });
    ref.read(followingMapProvider.notifier).seedStatus(id, nextState);
    if (!id.startsWith('viewer_')) {
      unawaited(
        nextState
            ? ref.read(socialRepositoryProvider).follow(id)
            : ref.read(socialRepositoryProvider).unfollow(id),
      );
    }
  }

  Future<bool?> _showUnfollowConfirmation(LiveViewerItem viewer) {
    return showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.55),
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
              decoration: BoxDecoration(
                color: const Color(0xFF161520).withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                  width: 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Viewer avatar with brand gradient ring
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

                  // Title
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

                  // Subtitle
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

                  // Both buttons placed below one by one
                  // 1. Unfollow button (consistent brand gradient)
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

                  // 2. Cancel button (glassy dark)
                  TapBounce(
                    onTap: () => Navigator.of(dialogCtx).pop(false),
                    child: Container(
                      height: 48,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final followingMap = ref.watch(followingMapProvider);
    final sheetHeight = MediaQuery.of(context).size.height * 0.65;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
        child: Container(
          height: sheetHeight,
          decoration: BoxDecoration(
            color: const Color(0xFF0F0E17).withValues(alpha: 0.58),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(
              top: BorderSide(
                color: Colors.white.withValues(alpha: 0.22),
                width: 1,
              ),
              left: BorderSide(
                color: Colors.white.withValues(alpha: 0.08),
                width: 0.8,
              ),
              right: BorderSide(
                color: Colors.white.withValues(alpha: 0.08),
                width: 0.8,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 24,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
          children: [
            // Top pill handle
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header title matching reference: GIFTERS & VIEWERS
            const Text(
              'GIFTERS & VIEWERS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                fontFamily: 'Roboto',
              ),
            ),
            const SizedBox(height: 14),

            // Scrollable list of viewers
            Expanded(
              child: ListView.builder(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                itemCount: _defaultViewers.length,
                itemBuilder: (context, index) {
                  final viewer = _defaultViewers[index];
                  final isFollowed = _localFollowed[viewer.id] ??
                      followingMap[viewer.id] ??
                      viewer.initialFollowed;

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.5),
                    child: Row(
                      children: [
                        // Avatar
                        Container(
                          width: 48,
                          height: 48,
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

                        // Name
                        Expanded(
                          child: Text(
                            viewer.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.1,
                              fontFamily: 'Roboto',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Plus / Checkmark circular action button
                        TapBounce(
                          onTap: () => _handleFollowTap(viewer),
                          child: Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withValues(alpha: 0.12),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  width: 1,
                                ),
                              ),
                              child: Center(
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 150),
                                  transitionBuilder: (child, anim) =>
                                      ScaleTransition(scale: anim, child: child),
                                  child: isFollowed
                                      ? const Icon(
                                          Icons.check_rounded,
                                          key: ValueKey('followed'),
                                          color: Colors.white,
                                          size: 19,
                                        )
                                      : const Icon(
                                          Icons.add_rounded,
                                          key: ValueKey('unfollowed'),
                                          color: Colors.white,
                                          size: 21,
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
  }
}
