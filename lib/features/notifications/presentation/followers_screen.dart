import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../social/presentation/social_providers.dart';

class FollowerUserItem {
  final String id;
  final String name;
  final String avatarAsset;
  final bool initialFollowed;

  const FollowerUserItem({
    required this.id,
    required this.name,
    required this.avatarAsset,
    this.initialFollowed = false,
  });
}

class FollowersScreen extends ConsumerStatefulWidget {
  const FollowersScreen({super.key});

  @override
  ConsumerState<FollowersScreen> createState() => _FollowersScreenState();
}

class _FollowersScreenState extends ConsumerState<FollowersScreen> {
  // Matching reference image: Olivia, Ethan, Sophia, Mason, Isabella
  final List<FollowerUserItem> _followers = const [
    FollowerUserItem(
      id: 'follower_olivia',
      name: 'Olivia',
      avatarAsset: 'assets/images/live/live_host_01.jpg',
      initialFollowed: true,
    ),
    FollowerUserItem(
      id: 'follower_ethan',
      name: 'Ethan',
      avatarAsset: 'assets/images/live/live_host_05.jpg',
      initialFollowed: false,
    ),
    FollowerUserItem(
      id: 'follower_sophia',
      name: 'Sophia',
      avatarAsset: 'assets/images/live/live_host_02.jpg',
      initialFollowed: true,
    ),
    FollowerUserItem(
      id: 'follower_mason',
      name: 'Mason',
      avatarAsset: 'assets/images/live/live_host_04.jpg',
      initialFollowed: false,
    ),
    FollowerUserItem(
      id: 'follower_isabella',
      name: 'Isabella',
      avatarAsset: 'assets/images/live/live_host_06.jpg',
      initialFollowed: true,
    ),
    FollowerUserItem(
      id: 'follower_lucas',
      name: 'Lucas',
      avatarAsset: 'assets/images/live/creator_media_05.jpg',
      initialFollowed: false,
    ),
    FollowerUserItem(
      id: 'follower_emma',
      name: 'Emma',
      avatarAsset: 'assets/images/live/live_host_03.jpg',
      initialFollowed: true,
    ),
  ];

  final Map<String, bool> _localFollowState = {};

  @override
  void initState() {
    super.initState();
    for (final u in _followers) {
      _localFollowState[u.id] = u.initialFollowed;
    }
  }

  bool _isFollowing(String id, Map<String, bool> globalFollowing) {
    if (globalFollowing.containsKey(id)) {
      return globalFollowing[id]!;
    }
    return _localFollowState[id] ?? false;
  }

  Future<void> _handleFollowClick(FollowerUserItem user, bool isCurrentlyFollowing) async {
    if (!isCurrentlyFollowing) {
      // Follow directly
      setState(() {
        _localFollowState[user.id] = true;
      });
      try {
        ref.read(followingMapProvider.notifier).setFollowing(user.id, true);
      } catch (_) {}
    } else {
      // Show confirmation popup in center for unfollow
      final shouldUnfollow = await _showUnfollowDialog(user);
      if (shouldUnfollow == true && mounted) {
        setState(() {
          _localFollowState[user.id] = false;
        });
        try {
          ref.read(followingMapProvider.notifier).setFollowing(user.id, false);
        } catch (_) {}
      }
    }
  }

  Future<bool?> _showUnfollowDialog(FollowerUserItem user) {
    final vox = context.amoraliv;
    final isDark = context.isDark;

    return showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (dialogCtx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1C2C) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark ? const Color(0xFF2E2B42) : const Color(0xFFE5E7EB),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.15),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // User avatar with brand gradient border
              Container(
                width: 68,
                height: 68,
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
                    user.avatarAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFE5E7EB),
                      child: Center(
                        child: Text(
                          user.name.isNotEmpty
                              ? user.name.characters.first.toUpperCase()
                              : '?',
                          style: TextStyle(
                            color: vox.ink,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Title
              Text(
                'Unfollow ${user.name}?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: vox.ink,
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 8),

              // Description
              Text(
                'Are you sure you want to unfollow this user?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: vox.muted,
                  fontSize: 14,
                  height: 1.35,
                  fontFamily: 'Roboto',
                ),
              ),
              const SizedBox(height: 24),

              // Unfollow button (app consistent brand gradient)
              TapBounce(
                onTap: () => Navigator.of(dialogCtx).pop(true),
                child: Container(
                  height: 48,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFA22CC).withValues(alpha: 0.35),
                        blurRadius: 12,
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
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Cancel button
              TapBounce(
                onTap: () => Navigator.of(dialogCtx).pop(false),
                child: Container(
                  height: 48,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: vox.ink,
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
    final vox = context.amoraliv;
    final isDark = context.isDark;
    final scaffoldBg =
        isDark ? Theme.of(context).scaffoldBackgroundColor : Colors.white;
    final globalFollowing = ref.watch(followingMapProvider);

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        backgroundColor: scaffoldBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: vox.ink, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Text(
          'Followers',
          style: TextStyle(
            color: vox.ink,
            fontFamily: 'Roboto',
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        centerTitle: false,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: _followers.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          final user = _followers[index];
          final following = _isFollowing(user.id, globalFollowing);

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                // Avatar
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF333338)
                          : const Color(0xFFE5E7EB),
                      width: 1,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      user.avatarAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: isDark
                            ? const Color(0xFF2C2C2E)
                            : const Color(0xFFE5E7EB),
                        child: Center(
                          child: Text(
                            user.name.isNotEmpty
                                ? user.name.characters.first.toUpperCase()
                                : '?',
                            style: TextStyle(
                              color: vox.ink,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),

                // Name
                Expanded(
                  child: Text(
                    user.name,
                    style: TextStyle(
                      color: vox.ink,
                      fontFamily: 'Roboto',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Follow / Following Action Button
                TapBounce(
                  onTap: () => _handleFollowClick(user, following),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 110,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: following
                          ? null
                          : const LinearGradient(
                              colors: [Color(0xFF936CE0), Color(0xFFFA22CC)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                      color: following
                          ? (isDark ? Colors.transparent : Colors.white)
                          : null,
                      border: following
                          ? Border.all(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.65)
                                  : const Color(0xFFD1D5DB),
                              width: 1.2,
                            )
                          : null,
                      boxShadow: following
                          ? null
                          : [
                              BoxShadow(
                                color: const Color(0xFFFA22CC)
                                    .withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                    ),
                    child: Text(
                      following ? 'Following' : 'Follow',
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: following ? vox.ink : Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
