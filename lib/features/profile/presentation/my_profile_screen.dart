import 'dart:io';

import 'package:appwrite/models.dart' as models;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/current_user_avatar.dart';
import '../../earnings/presentation/get_money_screen.dart';
import '../../live/presentation/go_live_preparation_screen.dart';
import '../../social/presentation/social_providers.dart';
import '../data/profile_providers.dart';
import '../data/profile_repository.dart';
import 'amora_cards_screen.dart';
import 'edit_profile_screen.dart';
import 'gifts_collection_screen.dart';

class MyProfileScreen extends ConsumerStatefulWidget {
  final models.Document? profile;

  const MyProfileScreen({super.key, this.profile});

  @override
  ConsumerState<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends ConsumerState<MyProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late PageController _pageController;
  int _currentPage = 0;

  ({int followers, int following, int posts}) _stats =
      (followers: 0, following: 0, posts: 0);
  final int _earned = 0;

  late models.Document? _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile ?? (sl.isRegistered<ProfileRepository>() ? sl<ProfileRepository>().peekMine() : null);
    _tabController = TabController(length: 2, vsync: this);
    _pageController = PageController(initialPage: 0);
    _loadStats();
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
    _pageController.dispose();
    super.dispose();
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
                            fontFamily: 'Outfit',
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
                        Icon(LucideIcons.gift, color: vox.ink, size: 24),
                        const SizedBox(width: 16),
                        Text(
                          'Gifts Collection',
                          style: TextStyle(
                            color: vox.ink,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Outfit',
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
                    fontFamily: 'Outfit',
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
        : social.avatarUrl(rawAvatar);

    return PopScope(
      canPop: _currentPage == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentPage != 0) {
          _pageController.animateToPage(
            0,
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic,
          );
        }
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Stack(
          children: [
            // Vertical PageView:
            // Page 0: Profile Overview (clean, without posts/moments)
            // Page 1: Posts & Moments section with well-aligned empty states
            PageView(
              controller: _pageController,
              scrollDirection: Axis.vertical,
              physics: const ClampingScrollPhysics(),
              onPageChanged: (idx) {
                if (mounted) {
                  setState(() => _currentPage = idx);
                }
              },
              children: [
                // SECTION 1: Profile Overview
                _buildSection1Overview(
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

                // SECTION 2: Posts & Moments View
                _buildSection2PostsAndMoments(
                  context,
                  vox,
                  isDark,
                  nameToDisplay,
                  handleToDisplay,
                  avatarUrl,
                ),
              ],
            ),

            // Fixed Floating Bottom Actions
            _buildFixedFloatingBottomActions(vox, isDark),
          ],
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
    return Stack(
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
                        Colors.black.withValues(alpha: isDark ? 0.45 : 0.25),
                        Colors.transparent,
                        Theme.of(context)
                            .scaffoldBackgroundColor
                            .withValues(alpha: 0.75),
                        Theme.of(context).scaffoldBackgroundColor,
                      ],
                      stops: const [0.0, 0.25, 0.65, 0.95],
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
                      icon: Icon(LucideIcons.upload, color: vox.ink, size: 20),
                      onPressed: () {},
                    ),
                    IconButton(
                      icon: Icon(Icons.more_vert, color: vox.ink, size: 24),
                      onPressed: _openProfileMoreSheet,
                    ),
                  ],
                ),
              ),

              // Spacer to push profile details to the bottom
              const Spacer(),

              // Profile Content details - BOTTOM ALIGNED properly above bottom buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Handle with dropdown chevron
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          handleToDisplay,
                          style: TextStyle(
                            color: vox.ink.withValues(alpha: 0.85),
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Outfit',
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: vox.ink.withValues(alpha: 0.85),
                          size: 18,
                        ),
                      ],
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
                              fontFamily: 'Outfit',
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
                              fontFamily: 'Outfit',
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

                    // Stats Row: Earned, Followers, Following, Fans + Withdraw button
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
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
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const GetMoneyScreen(),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(26),
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDark
                                  ? const Color(0xFF333333)
                                  : const Color(0xFFE5E5E5),
                            ),
                            child: Icon(
                              LucideIcons.wallet,
                              color: vox.ink,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Clearance for floating bottom buttons
              SizedBox(height: MediaQuery.paddingOf(context).bottom + 88),
            ],
          ),
        ),
      ],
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
    String handleToDisplay,
    String avatarUrl,
  ) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          // Top bar with down arrow & compact profile preview
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Back to profile',
                  icon: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: vox.ink,
                    size: 28,
                  ),
                  onPressed: () {
                    _pageController.animateToPage(
                      0,
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutCubic,
                    );
                  },
                ),
                const SizedBox(width: 4),
                // Compact avatar
                CurrentUserAvatar(
                  size: 34,
                  showBorder: false,
                  onTap: () {},
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        nameToDisplay,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: vox.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Outfit',
                        ),
                      ),
                      Text(
                        handleToDisplay,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: vox.muted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(LucideIcons.upload, color: vox.ink, size: 20),
                  onPressed: () {},
                ),
                IconButton(
                  icon: Icon(Icons.more_vert, color: vox.ink, size: 24),
                  onPressed: _openProfileMoreSheet,
                ),
              ],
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
              indicatorColor: vox.ink,
              indicatorWeight: 3,
              labelColor: vox.ink,
              unselectedLabelColor: vox.ink.withValues(alpha: 0.5),
              labelStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                fontFamily: 'Outfit',
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                fontFamily: 'Outfit',
              ),
              tabs: [
                Tab(text: 'Posts ${_stats.posts}'),
                const Tab(text: 'Moments 0'),
              ],
            ),
          ),

          // TabBarView with well-aligned empty states
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildEmptyState(
                  title: 'No Posts Yet',
                  subtitle: 'Photos and videos you create will appear here.',
                  icon: LucideIcons.image,
                  ink: vox.ink,
                  vox: vox,
                  isDark: isDark,
                ),
                _buildEmptyState(
                  title: 'No Moments Yet',
                  subtitle: 'Moments and daily stories will appear here.',
                  icon: LucideIcons.sparkles,
                  ink: vox.ink,
                  vox: vox,
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ],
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
            fontFamily: 'Outfit',
          ),
        ),
        const SizedBox(height: 3),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isDiamond) ...[
              Icon(LucideIcons.diamond, size: 13, color: ink),
              const SizedBox(width: 2),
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
                  fontFamily: 'Outfit',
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 100),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color:
                    isDark ? const Color(0xFF25222E) : const Color(0xFFF3F4F8),
                border: Border.all(
                  color: isDark ? vox.border : const Color(0xFFE5E7EB),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Icon(
                  icon,
                  color: vox.muted,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: ink,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                fontFamily: 'Outfit',
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: vox.muted,
                fontSize: 13.5,
                height: 1.4,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Fixed Floating Bottom Action Buttons ─────────────────────────────────

  Widget _buildFixedFloatingBottomActions(AmoraLivColors vox, bool isDark) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.paddingOf(context).bottom + 16,
          top: 16,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.0),
              Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.8),
              Theme.of(context).scaffoldBackgroundColor,
            ],
          ),
        ),
        child: Row(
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
                    onTap: () {},
                    child: const Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(LucideIcons.plusSquare,
                              color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Create Post',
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
                _buildFloatingCircleBtn(LucideIcons.diamond, vox.ink, isDark),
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
        ),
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
