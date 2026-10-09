import 'dart:io';
import 'dart:ui' show lerpDouble;

import 'package:appwrite/models.dart' as models;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';

import 'package:image_picker/image_picker.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../earnings/presentation/get_money_screen.dart';
import '../../live/presentation/go_live_preparation_screen.dart';
import '../../social/data/social_repository.dart';
import '../../social/presentation/create_post_screen.dart';
import '../../social/presentation/social_providers.dart';
import '../data/profile_providers.dart';
import '../data/profile_repository.dart';
import 'amora_cards_screen.dart';
import 'edit_profile_screen.dart';
import 'gifts_collection_screen.dart';
import 'profile_post_viewer_screen.dart';

class MyProfileScreen extends ConsumerStatefulWidget {
  final models.Document? profile;

  const MyProfileScreen({super.key, this.profile});

  @override
  ConsumerState<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends ConsumerState<MyProfileScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late ScrollController _postsScrollController;
  late AnimationController _slideController;
  late Animation<double> _slideAnimation;
  bool _isScrolledUp = false;

  ({int followers, int following, int posts}) _stats =
      (followers: 0, following: 0, posts: 0);
  final int _earned = 0;

  late models.Document? _profile;

  static final List<FeedPost> _demoPosts = [
    FeedPost(
      id: 'demo_post_1',
      authorId: 'me',
      authorName: '',
      authorAvatarFileId: '',
      imageFileId: 'assets/images/couples/couple_01.jpg',
      caption: 'Golden sunset by the shore 🌅✨',
      likeCount: 1420,
      commentCount: 42,
      liked: false,
      createdAt: DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
      kind: 'post',
    ),
    FeedPost(
      id: 'demo_post_2',
      authorId: 'me',
      authorName: '',
      authorAvatarFileId: '',
      imageFileId: 'assets/images/live/live_host_02.jpg',
      caption: 'Live in concert! What an electric night 🎤⚡',
      likeCount: 3890,
      commentCount: 112,
      liked: true,
      createdAt: DateTime.now().subtract(const Duration(hours: 5)).toIso8601String(),
      kind: 'video',
    ),
    FeedPost(
      id: 'demo_post_3',
      authorId: 'me',
      authorName: '',
      authorAvatarFileId: '',
      imageFileId: 'assets/images/couples/couple_02.jpg',
      caption: 'Summer days with the best crew 💖🥂',
      likeCount: 980,
      commentCount: 35,
      liked: false,
      createdAt: DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
      kind: 'post',
    ),
    FeedPost(
      id: 'demo_post_4',
      authorId: 'me',
      authorName: '',
      authorAvatarFileId: '',
      imageFileId: 'assets/images/live/live_host_03.jpg',
      caption: 'Late night DJ session & fresh beats 🎧🔥',
      likeCount: 2540,
      commentCount: 89,
      liked: false,
      createdAt: DateTime.now().subtract(const Duration(days: 2)).toIso8601String(),
      kind: 'video',
    ),
    FeedPost(
      id: 'demo_post_5',
      authorId: 'me',
      authorName: '',
      authorAvatarFileId: '',
      imageFileId: 'assets/images/couples/couple_03.jpg',
      caption: 'Golden hour aesthetic & peaceful vibes ✨',
      likeCount: 2140,
      commentCount: 58,
      liked: true,
      createdAt: DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
      kind: 'post',
    ),
    FeedPost(
      id: 'demo_post_6',
      authorId: 'me',
      authorName: '',
      authorAvatarFileId: '',
      imageFileId: 'assets/images/live/explore_lake.jpg',
      caption: 'Exploring alpine heights and hidden lakes 🏔️',
      likeCount: 1750,
      commentCount: 54,
      liked: false,
      createdAt: DateTime.now().subtract(const Duration(days: 4)).toIso8601String(),
      kind: 'video',
    ),
    FeedPost(
      id: 'demo_post_7',
      authorId: 'me',
      authorName: '',
      authorAvatarFileId: '',
      imageFileId: 'assets/images/couples/couple_04.jpg',
      caption: 'Angles and aesthetics 🤍✨',
      likeCount: 890,
      commentCount: 28,
      liked: false,
      createdAt: DateTime.now().subtract(const Duration(days: 5)).toIso8601String(),
      kind: 'post',
    ),
    FeedPost(
      id: 'demo_post_8',
      authorId: 'me',
      authorName: '',
      authorAvatarFileId: '',
      imageFileId: 'assets/images/live/explore_railway.jpg',
      caption: 'Journey through the green valleys 🚂🌿',
      likeCount: 3120,
      commentCount: 96,
      liked: false,
      createdAt: DateTime.now().subtract(const Duration(days: 6)).toIso8601String(),
      kind: 'video',
    ),
    FeedPost(
      id: 'demo_post_9',
      authorId: 'me',
      authorName: '',
      authorAvatarFileId: '',
      imageFileId: 'assets/images/couples/couple_05.jpg',
      caption: 'Moments to remember forever 🌸🤍',
      likeCount: 1240,
      commentCount: 47,
      liked: false,
      createdAt: DateTime.now().subtract(const Duration(days: 7)).toIso8601String(),
      kind: 'post',
    ),
  ];

  static const Map<String, String> _videoDurations = {
    'demo_post_2': '2:15',
    'demo_post_4': '0:45',
    'demo_post_6': '3:30',
    'demo_post_8': '1:20',
  };

  late List<FeedPost> _posts;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile ?? (sl.isRegistered<ProfileRepository>() ? sl<ProfileRepository>().peekMine() : null);
    _tabController = TabController(length: 2, vsync: this);
    _postsScrollController = ScrollController();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _slideAnimation = _slideController;
    final doc = _profile;
    final displayName = (doc?.data['displayName'] as String?)?.trim();
    final myName = (displayName != null && displayName.isNotEmpty)
        ? displayName
        : 'AmoraLiv User';
    final rawAvatar = (doc?.data['avatarFileId'] as String?)?.trim() ?? '';
    _posts = _demoPosts
        .map((p) => FeedPost(
              id: p.id,
              authorId: p.authorId,
              authorName: myName,
              authorAvatarFileId: rawAvatar,
              imageFileId: p.imageFileId,
              caption: p.caption,
              likeCount: p.likeCount,
              commentCount: p.commentCount,
              liked: p.liked,
              createdAt: p.createdAt,
              kind: p.kind,
              expiresAt: p.expiresAt,
            ))
        .toList();
    _loadStats();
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

  Future<void> _loadStats() async {
    final doc = _profile ?? (sl.isRegistered<ProfileRepository>() ? sl<ProfileRepository>().peekMine() : null);
    final authId = doc?.data['authId'] as String?;
    if (authId != null && authId.isNotEmpty) {
      try {
        final stats =
            await ref.read(socialRepositoryProvider).loadUserStats(authId);
        if (mounted) {
          setState(() {
            _stats = stats;
          });
        }
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _postsScrollController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  void _showCreatePostFlow() {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (dialogCtx) => _CreatePostTypeDialog(
        onSourceSelected: (source, isExclusive) {
          _pickMedia(source, isExclusive: isExclusive);
        },
      ),
    );
  }

  Future<void> _pickMedia(ImageSource source, {required bool isExclusive}) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        requestFullMetadata: false,
      );
      if (pickedFile == null || !mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CreatePostScreen(
            initialImagePath: pickedFile.path,
            isExclusive: isExclusive,
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open ${source == ImageSource.gallery ? "gallery" : "camera"}. Please check device permissions.',
          ),
        ),
      );
    }
  }

  Future<void> _openEditProfile() async {
    final currentDoc = _profile ?? (sl.isRegistered<ProfileRepository>() ? sl<ProfileRepository>().peekMine() : null);
    final updated = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(profile: currentDoc),
      ),
    );
    if (!mounted) return;
    if (updated is models.Document) {
      setState(() {
        _profile = updated;
      });
    } else {
      if (sl.isRegistered<ProfileRepository>()) {
        final fresh = sl<ProfileRepository>().peekMine();
        if (fresh != null) {
          setState(() {
            _profile = fresh;
          });
        }
      }
    }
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

  void _openProfileMoreSheet() {
    final vox = context.amoraliv;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (bottomSheetContext) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E22) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + 12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Grab handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 10, bottom: 8),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF48484E)
                        : const Color(0xFFD1D1D6),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Amora Cards Item
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.of(bottomSheetContext).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AmoraCardsScreen(),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        _buildAmoraCardsIcon(vox.ink, isDark),
                        const SizedBox(width: 16),
                        Text(
                          'Amora Cards',
                          style: TextStyle(
                            color: vox.ink,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Gifts Collection Item
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.of(bottomSheetContext).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const GiftsCollectionScreen(),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Icon(CupertinoIcons.gift_fill, color: vox.ink, size: 24),
                        const SizedBox(width: 16),
                        Text(
                          'Gifts Collection',
                          style: TextStyle(
                            color: vox.ink,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ],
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

  Widget _buildAmoraCardsIcon(Color color, bool isDark) {
    return SizedBox(
      width: 24,
      height: 24,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Back card
          Positioned(
            left: 0,
            bottom: 0,
            child: Container(
              width: 15,
              height: 20,
              decoration: BoxDecoration(
                border: Border.all(color: color, width: 1.8),
                borderRadius: BorderRadius.circular(3.5),
              ),
            ),
          ),
          // Front card with 'A'
          Positioned(
            right: 1,
            top: 0,
            child: Container(
              width: 15,
              height: 20,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E22) : Colors.white,
                border: Border.all(color: color, width: 1.8),
                borderRadius: BorderRadius.circular(3.5),
              ),
              child: Center(
                child: Text(
                  'A',
                  style: TextStyle(
                    color: color,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Roboto',
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Fallbacks from dynamic _profile
    final doc = ref.watch(myProfileProvider) ??
        _profile ??
        (sl.isRegistered<ProfileRepository>()
            ? sl<ProfileRepository>().peekMine()
            : null);
    final displayName = (doc?.data['displayName'] as String?)?.trim();
    final nameToDisplay = (displayName != null && displayName.isNotEmpty)
        ? displayName
        : 'AmoraLiv User';

    final rawUsername =
        (doc?.data['username'] as String?)?.trim() ?? 'amoraliv_user';
    final handleToDisplay =
        rawUsername.startsWith('@') ? rawUsername : '@$rawUsername';

    final bio = (doc?.data['bio'] as String?)?.trim() ??
        'AmoraLiv Developer Account';

    final rawAvatar = (doc?.data['avatarFileId'] as String?)?.trim() ?? '';
    final gender = (doc?.data['gender'] as String?)?.trim() ?? '';
    final dob = (doc?.data['dob'] as String?)?.trim() ?? '';
    final rawInterests = doc?.data['interests'];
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
    final fans = (doc?.data['fans'] as num?)?.toInt() ?? 0;

    final social = ref.read(socialRepositoryProvider);
    final avatarUrl = (doc == null || rawAvatar.isEmpty)
        ? ''
        : (rawAvatar.startsWith('assets/') ||
                rawAvatar.startsWith('/') ||
                rawAvatar.contains(r':\'))
            ? rawAvatar
            : social.avatarUrl(rawAvatar);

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

  // ─── Section 1: Profile Overview (Default View) ───────────────────────────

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
              // Top Nav Bar (with edit profile icon moved to top)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
                    IconButton(
                      tooltip: 'Edit Profile',
                      icon: Icon(LucideIcons.pencil, color: vox.ink, size: 20),
                      onPressed: _openEditProfile,
                    ),
                    IconButton(
                      tooltip: 'Share Profile',
                      icon: Icon(LucideIcons.upload, color: vox.ink, size: 20),
                      onPressed: () =>
                          _handleShareProfile(nameToDisplay, handleToDisplay),
                    ),
                    IconButton(
                      icon: Icon(Icons.more_vert, color: vox.ink, size: 24),
                      onPressed: _openProfileMoreSheet,
                    ),
                  ],
                ),
              ),

              // Responsive spacing pushing profile content down (matching creator profile screen)
              SizedBox(
                height: (MediaQuery.sizeOf(context).height * 0.28)
                    .clamp(185.0, 260.0),
              ),

              // Profile Content details - BOTTOM ALIGNED properly above bottom buttons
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
                        const Icon(Icons.verified, color: Colors.blue, size: 20),
                      ],
                    ),

                    // Age and status (single) as clean text below name (no box)
                    Builder(
                      builder: (_) {
                        final status = interests.contains('Single')
                            ? 'Single'
                            : (interests.isNotEmpty ? interests.first : 'Single');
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

                    // Stats Row: Earned, Followers, Following, Fans
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCol('Earned', '$_earned', true, vox.ink),
                        ),
                        Expanded(
                          child: _buildStatCol(
                              'Followers', '${_stats.followers}', false, vox.ink),
                        ),
                        Expanded(
                          child: _buildStatCol(
                              'Following', '${_stats.following}', false, vox.ink),
                        ),
                        Expanded(
                          child: _buildStatCol('Fans', '$fans', false, vox.ink),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Action buttons: Add Post, Video, Withdrawal (placed directly below stats)
                    _buildBottomActionsRow(vox, isDark),
                  ],
                ),
              ),

              // Clean responsive spacing above posts and moments section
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
      if (rawAvatar == 'assets/images/koala_profile_cover.jpg' ||
          rawAvatar == 'koala' ||
          rawAvatar.startsWith('assets/')) {
        return Image.asset(
          'assets/images/koala_profile_cover.jpg',
          fit: BoxFit.cover,
        );
      }
      if (avatarUrl.isNotEmpty) {
        return CachedNetworkImage(
          imageUrl: avatarUrl,
          fit: BoxFit.cover,
          errorWidget: (_, _, _) => Image.asset(
            'assets/images/koala_profile_cover.jpg',
            fit: BoxFit.cover,
          ),
        );
      }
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
          // When swiped up and user drags down from header, tab bar, or anywhere in section 2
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
                  opacity: ((_slideAnimation.value - 0.25) / 0.75).clamp(0.0, 1.0),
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

            // Tab bar (Posts & Moments)
            Container(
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
              child: TabBar(
                controller: _tabController,
                dividerColor: Colors.transparent,
                indicatorColor: vox.ink,
                indicatorWeight: 3,
                labelColor: vox.ink,
                unselectedLabelColor: vox.ink.withValues(alpha: 0.5),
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
                  Tab(text: 'Exclusive'),
                ],
              ),
            ),

            // TabBarView with demo posts grid or empty state
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _posts.isEmpty
                      ? _buildEmptyState(
                          title: 'No Posts Yet',
                          subtitle:
                              'Photos and videos you create will appear here.',
                          icon: LucideIcons.image,
                          ink: vox.ink,
                          vox: vox,
                          isDark: isDark,
                        )
                      : _buildPostsTab(
                          context,
                          vox,
                          isDark,
                          nameToDisplay,
                          avatarToDisplay,
                        ),
                  _buildEmptyState(
                    title: 'No Exclusive Yet',
                    subtitle: 'Exclusive content and posts will appear here.',
                    icon: LucideIcons.sparkles,
                    ink: vox.ink,
                    vox: vox,
                    isDark: isDark,
                  ),
                ],
              ),
            ),
            SizedBox(height: MediaQuery.paddingOf(context).bottom),
          ],
        ),
      ),
    );
  }

  Widget _buildPostsTab(
    BuildContext context,
    AmoraLivColors vox,
    bool isDark,
    String nameToDisplay,
    String avatarToDisplay,
  ) {
    final repo = ref.read(socialRepositoryProvider);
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
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        physics: _isScrolledUp
            ? const BouncingScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 3,
          crossAxisSpacing: 3,
          childAspectRatio: 0.60,
        ),
        itemCount: _posts.length,
        itemBuilder: (context, index) =>
            _postTile(_posts[index], repo, vox, isDark, nameToDisplay, avatarToDisplay),
      ),
    );
  }

  Widget _postTile(
    FeedPost post,
    SocialRepository repo,
    AmoraLivColors vox,
    bool isDark,
    String nameToDisplay,
    String avatarToDisplay,
  ) {
    final isVideo = post.kind == 'video';
    final duration = _videoDurations[post.id] ?? '1:30';

    return GestureDetector(
      onTap: () => _openPost(post, nameToDisplay, avatarToDisplay),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Real photo thumbnail
          _buildPostImage(post.imageFileId, repo),

          // Video: translucent circular play badge at top-left
          if (isVideo)
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.35),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.8),
                    width: 1.5,
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 15,
                  ),
                ),
              ),
            ),

          // Video: duration pill badge at bottom-right
          if (isVideo)
            Positioned(
              bottom: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  duration,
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
      ),
    );
  }

  Widget _buildPostImage(String imageFileId, SocialRepository repo) {
    if (imageFileId.startsWith('assets/')) {
      return Image.asset(
        imageFileId,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          color: const Color(0xFF26262B),
          child: const Center(
            child: Icon(LucideIcons.image, color: Colors.white24, size: 24),
          ),
        ),
      );
    }
    return CachedNetworkImage(
      imageUrl: imageFileId.startsWith('http')
          ? imageFileId
          : repo.postImageUrl(imageFileId),
      fit: BoxFit.cover,
      placeholder: (_, _) => Container(color: const Color(0xFF26262B)),
      errorWidget: (_, _, _) => Container(
        color: const Color(0xFF26262B),
        child: const Center(
          child: Icon(LucideIcons.image, color: Colors.white24, size: 24),
        ),
      ),
    );
  }

  Future<void> _openPost(
    FeedPost post,
    String nameToDisplay,
    String avatarToDisplay,
  ) async {
    final repo = ref.read(socialRepositoryProvider);
    final postForViewer = (!post.imageFileId.startsWith('assets/') &&
            !post.imageFileId.startsWith('http') &&
            !post.imageFileId.startsWith('/') &&
            !post.imageFileId.contains(r':\'))
        ? FeedPost(
            id: post.id,
            authorId: post.authorId,
            authorName: post.authorName,
            authorAvatarFileId: post.authorAvatarFileId,
            imageFileId: repo.postImageUrl(post.imageFileId),
            caption: post.caption,
            likeCount: post.likeCount,
            commentCount: post.commentCount,
            liked: post.liked,
            createdAt: post.createdAt,
            kind: post.kind,
            expiresAt: post.expiresAt,
          )
        : post;

    final updated = await Navigator.of(context).push<FeedPost>(
      MaterialPageRoute(
        builder: (_) => ProfilePostViewerScreen(
          post: postForViewer,
          authorName: nameToDisplay,
          authorAvatar: avatarToDisplay,
          onToggleLike: (before) async {
            final reconciled = before.copyWith(
              liked: !before.liked,
              likeCount: before.liked ? before.likeCount - 1 : before.likeCount + 1,
            );
            final idx = _posts.indexWhere((p) => p.id == reconciled.id);
            if (idx >= 0 && mounted) {
              setState(() {
                _posts[idx] = reconciled;
              });
            }
            return reconciled;
          },
        ),
      ),
    );
    if (!mounted || updated == null) return;
    final idx = _posts.indexWhere((p) => p.id == updated.id);
    if (idx >= 0) {
      setState(() {
        _posts[idx] = updated;
      });
    }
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
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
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
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics()),
            child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: constraints.maxHeight,
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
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
        ),
      );
    },
    );
  }

  // ─── Profile Action Buttons ─────────────────────────────────────────────────

  Widget _buildBottomActionsRow(AmoraLivColors vox, bool isDark) {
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
                onTap: _showCreatePostFlow,
                child: const Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.plusSquare,
                          color: Colors.white, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Add Post',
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
        const SizedBox(width: 16),
        _buildFloatingCircleBtn(
          LucideIcons.video,
          vox.ink,
          isDark,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const GoLivePreparationScreen(),
              ),
            );
          },
        ),
        const SizedBox(width: 16),
        Stack(
          clipBehavior: Clip.none,
          children: [
            _buildFloatingCircleBtn(
              LucideIcons.wallet,
              vox.ink,
              isDark,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const GetMoneyScreen(),
                  ),
                );
              },
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFFFA22CC),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ],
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
        color: isDark ? const Color(0xFF333333) : const Color(0xFFE5E5E5),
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

class _CreatePostTypeDialog extends StatefulWidget {
  final void Function(ImageSource source, bool isExclusive) onSourceSelected;

  const _CreatePostTypeDialog({required this.onSourceSelected});

  @override
  State<_CreatePostTypeDialog> createState() => _CreatePostTypeDialogState();
}

class _CreatePostTypeDialogState extends State<_CreatePostTypeDialog> {
  int _step = 0; // 0 = Choose Post Type, 1 = Select Media Source
  bool _isExclusive = false;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
        decoration: BoxDecoration(
          color: const Color(0xFF101014),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.08),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.55),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: _step == 0 ? _buildStep1() : _buildStep2(),
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return Column(
      key: const ValueKey('step_choose_type'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Choose Post Type',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            fontFamily: 'Roboto',
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Select the type of post you want to\ncreate',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 14,
            fontFamily: 'Roboto',
            height: 1.35,
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            // Regular
            Expanded(
              child: _buildTypeCard(
                icon: LucideIcons.globe,
                title: 'Regular',
                subtitle: 'Visible to all',
                onTap: () {
                  setState(() {
                    _isExclusive = false;
                    _step = 1;
                  });
                },
              ),
            ),
            const SizedBox(width: 14),
            // Exclusive
            Expanded(
              child: _buildTypeCard(
                icon: LucideIcons.lock,
                title: 'Exclusive',
                subtitle: 'For subscribers',
                onTap: () {
                  setState(() {
                    _isExclusive = true;
                    _step = 1;
                  });
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Center(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.of(context).pop(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      key: const ValueKey('step_select_media'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Select Media Source',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            fontFamily: 'Roboto',
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Choose how you want to add your\nmedia',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.7),
            fontSize: 14,
            fontFamily: 'Roboto',
            height: 1.35,
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            // Gallery
            Expanded(
              child: _buildSourceCard(
                icon: LucideIcons.image,
                label: 'Gallery',
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onSourceSelected(ImageSource.gallery, _isExclusive);
                },
              ),
            ),
            const SizedBox(width: 14),
            // Camera
            Expanded(
              child: _buildSourceCard(
                icon: LucideIcons.camera,
                label: 'Camera',
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onSourceSelected(ImageSource.camera, _isExclusive);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Center(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.of(context).pop(),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTypeCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFF26262B),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Clean icon with NO round background
              Icon(
                icon,
                color: Colors.white,
                size: 36,
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 12.5,
                  fontFamily: 'Roboto',
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSourceCard({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFF26262B),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Clean icon with NO round background
              Icon(
                icon,
                color: Colors.white,
                size: 38,
              ),
              const SizedBox(height: 14),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


