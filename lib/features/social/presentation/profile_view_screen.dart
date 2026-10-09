import 'dart:io';
import 'dart:ui' show lerpDouble;

import 'package:appwrite/models.dart' as models;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/env/app_env.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../calls/presentation/outgoing_call_screen.dart';
import '../../chat/data/chat_repository.dart';
import '../../chat/presentation/chat_thread_screen.dart';
import '../../live/data/live_repository.dart';
import '../../live/presentation/become_a_fan_sheet.dart';
import '../../live/presentation/live_creator_profile_sheet.dart';
import '../../profile/data/blocked_users_provider.dart';
import '../../profile/data/managed_admins_provider.dart';
import '../../profile/presentation/edit_profile_screen.dart';
import '../../profile/presentation/profile_post_viewer_screen.dart';
import '../data/social_repository.dart';
import 'social_providers.dart';

class ProfileViewScreen extends ConsumerStatefulWidget {
  final String authId;
  final String displayName;
  final bool? initialFollowing;
  final String? avatarUrl;

  const ProfileViewScreen({
    super.key,
    required this.authId,
    required this.displayName,
    this.initialFollowing,
    this.avatarUrl,
  });

  @override
  ConsumerState<ProfileViewScreen> createState() => _ProfileViewScreenState();
}

class _ProfileViewScreenState extends ConsumerState<ProfileViewScreen>
    with TickerProviderStateMixin {
  int _selectedTabIndex = 0; // 0: All, 1: Videos, 2: Exclusive

  static const List<CreatorMediaItem> _creatorMediaItems = [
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
      return _creatorMediaItems
          .where((m) => m.type == CreatorMediaType.video)
          .toList();
    } else if (_selectedTabIndex == 2) {
      return _creatorMediaItems.where((m) => m.isExclusive).toList();
    } else {
      return _creatorMediaItems;
    }
  }
  late ScrollController _postsScrollController;
  late AnimationController _slideController;
  late Animation<double> _slideAnimation;
  bool _isScrolledUp = false;

  models.Document? _user;
  bool _following = false;
  String _myRole = '';
  String? _myAuthId;
  ({int followers, int following, int posts}) _stats =
      (followers: 0, following: 0, posts: 0);
  int _fans = 0;

  bool get _isSelf =>
      _myAuthId != null && _myAuthId!.isNotEmpty && _myAuthId == widget.authId;

  @override
  void initState() {
    super.initState();
    _postsScrollController = ScrollController();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _slideAnimation = _slideController;

    final cached = ref.read(followingMapProvider)[widget.authId];
    _following = widget.initialFollowing ?? cached ?? false;
    _stats = (
      followers: _following ? 1 : 0,
      following: 0,
      posts: _creatorMediaItems.length,
    );
    if (widget.initialFollowing != null && cached != widget.initialFollowing) {
      Future.microtask(() {
        if (mounted) {
          ref
              .read(followingMapProvider.notifier)
              .seedStatus(widget.authId, widget.initialFollowing!);
        }
      });
    }

    _load();
  }

  Future<void> _load() async {
    await Future<void>.delayed(Duration.zero);
    if (!mounted) return;
    final repo = ref.read(socialRepositoryProvider);
    try {
      final results = await Future.wait([
        repo.loadUserProfile(widget.authId),
        repo.loadUserPosts(widget.authId, fallbackName: widget.displayName),
        ref.read(followingMapProvider.notifier).check(widget.authId),
        repo.loadUserStats(widget.authId),
        repo.myRole(),
        repo.myAuthId(),
      ]);
      if (!mounted) return;
      final user = results[0] as models.Document?;
      final isF = results[2] as bool;
      final rawStats = results[3] as ({int followers, int following, int posts});
      final adjustedFollowers =
          isF && rawStats.followers == 0 ? 1 : rawStats.followers;
      final fansCount = (user?.data['fans'] as num?)?.toInt() ?? 0;

      setState(() {
        _user = user;
        _following = isF;
        _stats = (
          followers: adjustedFollowers,
          following: rawStats.following,
          posts: rawStats.posts > 0 ? rawStats.posts : _creatorMediaItems.length,
        );
        _fans = fansCount;
        _myRole = (results[4] as String?) ?? '';
        _myAuthId = results[5] as String?;
      });
    } catch (_) {}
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

  Future<void> _toggleFollow() async {
    final current = ref.read(followingMapProvider)[widget.authId] ?? _following;
    final target = !current;
    setState(() {
      _following = target;
      _stats = (
        followers: target
            ? _stats.followers + 1
            : (_stats.followers - 1).clamp(0, 1 << 30),
        following: _stats.following,
        posts: _stats.posts,
      );
    });
    await ref.read(followingMapProvider.notifier).toggle(widget.authId);
  }

  Future<void> _handleShareProfile(String name, String handle) async {
    try {
      final cleanHandle =
          handle.startsWith('@') ? handle.substring(1) : handle;
      final text =
          'Check out $name (@$cleanHandle) on AmoraLiv: https://amoraliv.app/creator/$cleanHandle';
      final box = context.findRenderObject() as RenderBox?;
      final origin =
          box != null ? (box.localToGlobal(Offset.zero) & box.size) : null;
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: '$name on AmoraLiv',
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      debugPrint('Share profile error: $e');
    }
  }

  void _openProfileMoreSheet(
    BuildContext context,
    String displayName,
    String handle,
  ) {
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

              // Centered user handle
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

  void _showMakeAdminConfirmationSheet(
    BuildContext context,
    String displayName,
    String handle,
  ) {
    final hostKey = widget.authId;
    final rawAvatar =
        (_user?.data['avatarFileId'] as String?) ?? (widget.avatarUrl ?? '');
    final String avatar =
        rawAvatar.isNotEmpty ? rawAvatar : 'assets/images/admin_1.png';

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
    final hostKey = widget.authId;
    final rawAvatar =
        (_user?.data['avatarFileId'] as String?) ?? (widget.avatarUrl ?? '');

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
                      avatarAsset: rawAvatar.isNotEmpty ? rawAvatar : null,
                      blockedAt: DateTime.now(),
                    ),
                  );

                  Navigator.of(ctx).pop();
                  Navigator.of(context).pop();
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
              _buildReportOption(ctx, 'Harassment or bullying'),
              _buildReportOption(ctx, 'Inappropriate content'),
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Report submitted for $option. Thank you for keeping AmoraLiv safe.',
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: const Color(0xFF161524),
          ),
        );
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

  Future<void> _openEditProfile() async {
    final updated = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(profile: _user),
      ),
    );
    if (!mounted) return;
    if (updated is models.Document) {
      setState(() {
        _user = updated;
      });
    }
  }

  @override
  void dispose() {
    _postsScrollController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final user = _user;
    final displayName =
        (user?.data['displayName'] as String?)?.trim() ?? widget.displayName;
    final nameToDisplay =
        displayName.isNotEmpty ? displayName : 'AmoraLiv User';

    final rawUsername = (user?.data['username'] as String?)?.trim() ??
        displayName.toLowerCase().replaceAll(' ', '_');
    final handleToDisplay =
        rawUsername.startsWith('@') ? rawUsername : '@$rawUsername';

    final bio = (user?.data['bio'] as String?)?.trim() ??
        'AmoraLiv Creator ✨';

    final rawAvatar = (user?.data['avatarFileId'] as String?)?.trim() ??
        (widget.avatarUrl ?? '');
    final gender = (user?.data['gender'] as String?)?.trim() ?? '';
    final dob = (user?.data['dob'] as String?)?.trim() ?? '';
    final rawInterests = user?.data['interests'];
    final List<String> interests = (rawInterests is List)
        ? rawInterests
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];
    int? age;
    if (dob.isNotEmpty) {
      final match = RegExp(r'\b(19\d\d|20\d\d)\b').firstMatch(dob);
      if (match != null) {
        final year = int.tryParse(match.group(1)!);
        if (year != null) {
          age = DateTime.now().year - year;
        }
      }
    }
    final fans = _fans;

    final role = (user?.data['role'] as String?) ?? '';
    final canCall = AppEnv.enablePrivateCalls &&
        !_isSelf &&
        _myRole == 'boy' &&
        role == 'girl';

    final social = ref.read(socialRepositoryProvider);
    final avatarUrl = rawAvatar.isEmpty
        ? ''
        : (rawAvatar.startsWith('assets/') ||
                rawAvatar.startsWith('http://') ||
                rawAvatar.startsWith('https://') ||
                rawAvatar.startsWith('/') ||
                rawAvatar.contains(r':\'))
            ? rawAvatar
            : social.avatarUrl(rawAvatar);

    final isFollow =
        ref.watch(followingMapProvider)[widget.authId] ?? _following;

    return PopScope(
      canPop: !_isScrolledUp,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isScrolledUp) {
          _slideDown();
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: ClipRect(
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
                        context,
                        vox,
                        isDark,
                        nameToDisplay,
                        handleToDisplay,
                        bio,
                        avatarUrl,
                        rawAvatar,
                        gender,
                        age,
                        interests,
                        fans,
                        canCall,
                        isFollow,
                      ),
                    ),
                  ),

                  // SECTION 2: Posts & Moments Section (Slides up smoothly)
                  LayoutId(
                    id: _ProfileSlot.posts,
                    child: _buildSection2PostsAndMoments(
                      context,
                      vox,
                      isDark,
                      nameToDisplay,
                      avatarUrl.isNotEmpty ? avatarUrl : rawAvatar,
                      handleToDisplay,
                      isFollow,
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

  Widget _buildSection1Overview(
    BuildContext context,
    AmoraLivColors vox,
    bool isDark,
    String nameToDisplay,
    String handleToDisplay,
    String bio,
    String avatarUrl,
    String rawAvatar,
    String gender,
    int? age,
    List<String> interests,
    int fans,
    bool canCall,
    bool isFollow,
  ) {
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
                _buildCoverImage(rawAvatar, avatarUrl),
                // Smooth gradient blending down into scaffold background
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: isDark ? 0.60 : 0.30),
                          Colors.black.withValues(alpha: isDark ? 0.10 : 0.05),
                          Theme.of(context)
                              .scaffoldBackgroundColor
                              .withValues(alpha: 0.88),
                          Theme.of(context).scaffoldBackgroundColor,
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
                // Top Nav Bar
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: vox.ink,
                          size: 20,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const Spacer(),
                      if (_isSelf)
                        IconButton(
                          tooltip: 'Edit Profile',
                          icon: Icon(LucideIcons.pencil,
                              color: vox.ink, size: 20),
                          onPressed: _openEditProfile,
                        ),
                      IconButton(
                        tooltip: 'Share Profile',
                        icon:
                            Icon(LucideIcons.upload, color: vox.ink, size: 20),
                        onPressed: () =>
                            _handleShareProfile(nameToDisplay, handleToDisplay),
                      ),
                      IconButton(
                        icon: Icon(Icons.more_vert, color: vox.ink, size: 24),
                        onPressed: () => _openProfileMoreSheet(
                          context,
                          nameToDisplay,
                          handleToDisplay,
                        ),
                      ),
                    ],
                  ),
                ),

                // Responsive spacing pushing profile content down
                SizedBox(
                  height: (MediaQuery.sizeOf(context).height * 0.28)
                      .clamp(185.0, 260.0),
                ),

                // Profile Content details
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Handle
                      Text(
                        handleToDisplay,
                        style: TextStyle(
                          color: vox.ink.withValues(alpha: 0.85),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Roboto',
                        ),
                      ),

                      const SizedBox(height: 6),

                      // Name + Verified Badge
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              nameToDisplay,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: vox.ink,
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                                fontFamily: 'Roboto',
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.verified,
                              color: Colors.blue, size: 20),
                        ],
                      ),

                      // Age and status
                      Builder(
                        builder: (_) {
                          final status = interests.contains('Single')
                              ? 'Single'
                              : (interests.isNotEmpty
                                  ? interests.first
                                  : (gender.isNotEmpty ? gender : 'Active'));
                          final ageStatusText =
                              age != null ? '$age · $status' : status;
                          return Padding(
                            padding: const EdgeInsets.only(top: 3, bottom: 6),
                            child: Text(
                              ageStatusText,
                              style: TextStyle(
                                color: vox.ink.withValues(alpha: 0.8),
                                fontSize: 14.5,
                                fontWeight: FontWeight.w500,
                                fontFamily: 'Roboto',
                              ),
                            ),
                          );
                        },
                      ),

                      // Bio
                      Text(
                        bio,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: vox.ink.withValues(alpha: 0.85),
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Stats Row: Posts, Followers, Following, Fans
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatCol(
                                'Posts', '${_stats.posts}', false, vox.ink),
                          ),
                          Expanded(
                            child: _buildStatCol('Followers',
                                '${_stats.followers}', false, vox.ink),
                          ),
                          Expanded(
                            child: _buildStatCol('Following',
                                '${_stats.following}', false, vox.ink),
                          ),
                          Expanded(
                            child:
                                _buildStatCol('Fans', '$fans', false, vox.ink),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // Action buttons: Follow / Following, Message, Call
                      _buildBottomActionsRow(
                        vox: vox,
                        isDark: isDark,
                        isFollow: isFollow,
                        nameToDisplay: nameToDisplay,
                        avatarUrl: avatarUrl,
                        canCall: canCall,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverImage(String rawAvatar, String avatarUrl) {
    if (rawAvatar.isNotEmpty) {
      if (rawAvatar.startsWith('/') ||
          rawAvatar.contains(r':\') ||
          File(rawAvatar).existsSync()) {
        return Image.file(
          File(rawAvatar),
          fit: BoxFit.cover,
        );
      }
      if (rawAvatar.startsWith('assets/')) {
        return Image.asset(
          rawAvatar,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Image.asset(
            'assets/images/koala_profile_cover.jpg',
            fit: BoxFit.cover,
          ),
        );
      }
      if (avatarUrl.isNotEmpty) {
        if (avatarUrl.startsWith('assets/')) {
          return Image.asset(
            avatarUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Image.asset(
              'assets/images/koala_profile_cover.jpg',
              fit: BoxFit.cover,
            ),
          );
        }
        return CachedNetworkImage(
          imageUrl: avatarUrl,
          fit: BoxFit.cover,
          errorWidget: (_, _, _) => Image.asset(
            'assets/images/koala_profile_cover.jpg',
            fit: BoxFit.cover,
          ),
        );
      }
    } else if (avatarUrl.isNotEmpty) {
      if (avatarUrl.startsWith('assets/')) {
        return Image.asset(
          avatarUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Image.asset(
            'assets/images/koala_profile_cover.jpg',
            fit: BoxFit.cover,
          ),
        );
      }
      return CachedNetworkImage(
        imageUrl: avatarUrl,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => Image.asset(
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

  // ─── Section 2: Posts & Moments View ──────────────────────────────────────

  Widget _buildSection2PostsAndMoments(
    BuildContext context,
    AmoraLivColors vox,
    bool isDark,
    String nameToDisplay,
    String avatarToDisplay,
    String handleToDisplay,
    bool isFollow,
  ) {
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
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
        ),
        child: Column(
          children: [
            // Smoothly animated header bar when sliding/slid up
            ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: const Cubic(0.16, 1.0, 0.3, 1.0).transform(
                  ((_slideAnimation.value - 0.15) / 0.85).clamp(0.0, 1.0),
                ),
                child: Opacity(
                  opacity:
                      ((_slideAnimation.value - 0.25) / 0.75).clamp(0.0, 1.0),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 4),
                      child: Row(
                        children: [
                          IconButton(
                            icon: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: vox.ink,
                              size: 20,
                            ),
                            onPressed: _slideDown,
                          ),
                          Text(
                            nameToDisplay,
                            style: TextStyle(
                              color: vox.ink,
                              fontSize: 17.5,
                              fontWeight: FontWeight.bold,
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

            // Reference Tabs Row (All | Videos | Exclusive)
            _buildReferenceTabsRow(vox, isDark),

            // 3-Column Grid of Media
            Expanded(
              child: _buildPostsGrid(
                context,
                vox,
                isDark,
                nameToDisplay,
                avatarToDisplay,
                handleToDisplay,
                isFollow,
              ),
            ),
            SizedBox(height: MediaQuery.paddingOf(context).bottom),
          ],
        ),
      ),
    );
  }

  // ─── Uploaded Reference Tabs Row (All | Videos | Exclusive) ───────────────

  Widget _buildReferenceTabsRow(AmoraLivColors vox, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isDark
                ? const Color(0xFF333333)
                : const Color(0xFFE5E5E5),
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
              vox: vox,
              isDark: isDark,
            ),
          ),
          Expanded(
            child: _buildReferenceTab(
              index: 1,
              icon: Icons.play_circle_outline_rounded,
              label: 'Videos',
              vox: vox,
              isDark: isDark,
            ),
          ),
          Expanded(
            child: _buildReferenceTab(
              index: 2,
              icon: Icons.star_outline_rounded,
              label: 'Exclusive',
              vox: vox,
              isDark: isDark,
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
    required AmoraLivColors vox,
    required bool isDark,
  }) {
    final isSelected = _selectedTabIndex == index;
    const activeColor = Color(0xFFFA22CC);
    final inactiveColor = isDark
        ? Colors.white.withValues(alpha: 0.85)
        : vox.ink.withValues(alpha: 0.65);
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

  Widget _buildPostsGrid(
    BuildContext context,
    AmoraLivColors vox,
    bool isDark,
    String nameToDisplay,
    String avatarToDisplay,
    String handleToDisplay,
    bool isFollow,
  ) {
    final items = _displayedItems;
    if (items.isEmpty) {
      return _buildEmptyState(
        title: _selectedTabIndex == 1
            ? 'No Videos Yet'
            : (_selectedTabIndex == 2
                ? 'No Exclusive Content'
                : 'No Posts Yet'),
        subtitle: _selectedTabIndex == 2
            ? 'Exclusive content will appear here.'
            : 'Media from this user will appear here.',
        icon: _selectedTabIndex == 2
            ? Icons.star_rounded
            : (_selectedTabIndex == 1
                ? Icons.play_circle_outline_rounded
                : Icons.grid_view_rounded),
        ink: vox.ink,
        vox: vox,
        isDark: isDark,
      );
    }

    return NotificationListener<ScrollNotification>(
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
      child: GridView.builder(
        controller: _postsScrollController,
        padding: const EdgeInsets.only(top: 4, bottom: 24),
        physics: _isScrolledUp
            ? const BouncingScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 2,
          crossAxisSpacing: 2,
          childAspectRatio: 0.605,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) => _buildMediaGridTile(
          items[index],
          handleToDisplay,
          nameToDisplay,
          avatarToDisplay,
          isFollow,
        ),
      ),
    );
  }

  Widget _buildMediaGridTile(
    CreatorMediaItem item,
    String handle,
    String displayName,
    String avatarUrl,
    bool isFollow,
  ) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        _openCreatorMediaItem(
          item,
          displayName,
          avatarUrl,
          isFollow,
        );
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Base image asset
          if (item.asset.startsWith('assets/'))
            Image.asset(
              item.asset,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: const Color(0xFF1B1A28),
                child: const Center(
                  child: Icon(Icons.broken_image_rounded, color: Colors.white38),
                ),
              ),
            )
          else if (item.asset.startsWith('http'))
            CachedNetworkImage(
              imageUrl: item.asset,
              fit: BoxFit.cover,
              placeholder: (_, _) => Container(color: const Color(0xFF1B1A28)),
              errorWidget: (_, _, _) => Container(
                color: const Color(0xFF1B1A28),
                child: const Center(
                  child: Icon(Icons.broken_image_rounded, color: Colors.white38),
                ),
              ),
            )
          else
            Image.file(
              File(item.asset),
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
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

  void _openCreatorMediaItem(
    CreatorMediaItem item,
    String displayName,
    String avatarToDisplay,
    bool isFollowing,
  ) {
    final avatar = avatarToDisplay.isNotEmpty
        ? avatarToDisplay
        : 'assets/images/admin_1.png';

    final feedPost = FeedPost(
      id: item.id,
      authorId: widget.authId,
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
          onToggleFollow: _toggleFollow,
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

  // ─── Helpers ──────────────────────────────────────────────────────────────

  Widget _buildStatCol(String label, String value, bool isDiamond, Color ink) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: ink.withValues(alpha: 0.7),
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            fontFamily: 'Roboto',
          ),
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (isDiamond) ...[
              const Text(
                '💎',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEmptyState({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color ink,
    required AmoraLivColors vox,
    required bool isDark,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics()),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
            ),
            child: Center(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      color: vox.muted,
                      size: 38,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Roboto',
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: vox.muted,
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w400,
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
  }

  // ─── Profile Action Buttons ───────────────────────────────────────────────

  Widget _buildBottomActionsRow({
    required AmoraLivColors vox,
    required bool isDark,
    required bool isFollow,
    required String nameToDisplay,
    required String avatarUrl,
    required bool canCall,
  }) {
    if (_isSelf) {
      return Row(
        children: [
          Expanded(
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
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
                    color: const Color(0xFFFA22CC).withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(26),
                  onTap: _openEditProfile,
                  child: const Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(LucideIcons.pencil, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Edit Profile',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        // Follow / Following button
        Expanded(
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: !isFollow
                  ? const LinearGradient(
                      colors: [
                        Color(0xFFFA22CC),
                        Color(0xFF936CE0),
                        Color(0xFF34ACEA),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    )
                  : null,
              color: isFollow
                  ? (isDark ? const Color(0xFF26262B) : const Color(0xFFE5E5E5))
                  : null,
              boxShadow: !isFollow
                  ? [
                      BoxShadow(
                        color: const Color(0xFFFA22CC).withValues(alpha: 0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(26),
                onTap: _toggleFollow,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isFollow ? LucideIcons.userMinus : LucideIcons.userPlus,
                        color: isFollow ? vox.ink : Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isFollow ? 'Unfollow' : 'Follow',
                        style: TextStyle(
                          color: isFollow ? vox.ink : Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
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

        // Message icon placed freely without a round box
        TapBounce(
          onTap: () {
            ChatRepository.registerChatPeer(
              authId: widget.authId,
              displayName: nameToDisplay,
              avatarUrl: avatarUrl.isNotEmpty ? avatarUrl : null,
            );
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ChatThreadScreen(
                  otherAuthId: widget.authId,
                  otherDisplayName: nameToDisplay,
                ),
              ),
            );
          },
          child: SizedBox(
            width: 40,
            height: 52,
            child: Center(
              child: Icon(
                LucideIcons.messageCircle,
                color: vox.ink,
                size: 26,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),

        // Gift icon placed freely
        TapBounce(
          onTap: () => _openGiftSheet(nameToDisplay),
          child: SizedBox(
            width: 40,
            height: 52,
            child: Center(
              child: Icon(
                CupertinoIcons.gift_fill,
                color: vox.ink,
                size: 26,
              ),
            ),
          ),
        ),
        // Become a Fan icon (placed freely, smoothly appears only when following with same fan icon as live screen)
        AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutBack,
                ),
                child: child,
              ),
            ),
            child: isFollow
                ? Row(
                    key: const ValueKey('fan_button_active'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(width: 6),
                      TapBounce(
                        onTap: () => _openBecomeAFan(nameToDisplay, avatarUrl),
                        child: SizedBox(
                          width: 40,
                          height: 52,
                          child: Center(
                            child: Icon(
                              Icons.favorite_rounded,
                              color: vox.ink,
                              size: 27,
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(key: ValueKey('fan_button_hidden')),
          ),
        ),

        // Private call button (if eligible)
        if (canCall) ...[
          const SizedBox(width: 6),
          _buildFloatingCircleBtn(
            LucideIcons.phone,
            vox.ink,
            isDark,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => OutgoingCallScreen(
                    calleeAuthId: widget.authId,
                    calleeName: nameToDisplay,
                    kind: 'audio',
                  ),
                ),
              );
            },
          ),
        ],
      ],
    );
  }

  void _openGiftSheet(String nameToDisplay) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragEnd: (details) {
            if ((details.primaryVelocity ?? 0) > 100) {
              Navigator.of(sheetContext).pop();
            }
          },
          onVerticalDragUpdate: (details) {
            if ((details.primaryDelta ?? 0) > 8) {
              Navigator.of(sheetContext).pop();
            }
          },
          child: Container(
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
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(sheetContext).pop(),
                  child: Container(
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
                            'To $nameToDisplay',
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
                  child: GridView.builder(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    shrinkWrap: true,
                    itemCount: kPostGifts.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.84,
                    ),
                    itemBuilder: (_, i) {
                      final gift = kPostGifts[i];
                      return TapBounce(
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('🎉 Sent ${gift.name} to $nameToDisplay!'),
                              backgroundColor: const Color(0xFFFA22CC),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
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
                                    const Icon(
                                      Icons.monetization_on_rounded,
                                      color: Colors.amber,
                                      size: 11,
                                    ),
                                    const SizedBox(width: 2),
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
              ],
            ),
          ),
        );
      },
    );
  }

  void _openBecomeAFan(String nameToDisplay, String avatarUrl) {
    final fanRoom = LiveRoom(
      id: widget.authId,
      hostId: widget.authId,
      hostName: nameToDisplay,
      hostAvatarFileId: avatarUrl,
      title: '$nameToDisplay\'s Fan Club',
      mode: 'solo',
      status: 'live',
      zegoRoomId: 'fan_${widget.authId}',
      viewerCount: _fans,
      coHostIds: const [],
      startedAt: DateTime.now().toIso8601String(),
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (fanCtx) => BecomeAFanSheet(
        room: fanRoom,
        onBecomeFan: (plan) {
          showFanSubscriptionPayModal(
            context: fanCtx,
            room: fanRoom,
            plan: plan,
            onPaymentComplete: () {
              Navigator.of(fanCtx).pop();
              setState(() {
                _fans += 1;
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Congratulations! You are now a ${plan.title} of $nameToDisplay! 🎉',
                  ),
                  backgroundColor: const Color(0xFF936CE0),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildFloatingCircleBtn(
    IconData icon,
    Color ink,
    bool isDark, {
    VoidCallback? onTap,
  }) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? const Color(0xFF26262B) : const Color(0xFFE5E5E5),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap ?? () {},
          child: Center(
            child: Icon(icon, color: ink, size: 22),
          ),
        ),
      ),
    );
  }
}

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
