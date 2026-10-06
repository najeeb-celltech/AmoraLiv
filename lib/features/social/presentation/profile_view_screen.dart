import 'package:appwrite/models.dart' as models;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/env/app_env.dart';
import '../../../core/presence/presence_status.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../../calls/presentation/outgoing_call_screen.dart';
import '../../chat/data/chat_repository.dart';
import '../../chat/presentation/chat_thread_screen.dart';
import '../../commerce/presentation/reseller_chip.dart';
import '../../commerce/presentation/user_badge_row.dart';
import '../../support/presentation/report_user_sheet.dart';
import '../data/social_repository.dart';
import 'post_viewer_sheet.dart';
import 'social_providers.dart';
import 'story_avatar_ring.dart';
import 'story_viewer.dart';

class ProfileViewScreen extends ConsumerStatefulWidget {
  final String authId;
  final String displayName;
  final bool? initialFollowing;
  const ProfileViewScreen({
    super.key,
    required this.authId,
    required this.displayName,
    this.initialFollowing,
  });

  @override
  ConsumerState<ProfileViewScreen> createState() => _ProfileViewScreenState();
}

class _ProfileViewScreenState extends ConsumerState<ProfileViewScreen> {
  models.Document? _user;
  List<FeedPost> _posts = [];
  StoryRing? _story;
  bool _following = false;
  bool _loading = true;
  bool _loadingMorePosts = false;
  bool _hasMorePosts = true;
  String _myRole = '';
  String? _myAuthId;
  ({int followers, int following, int posts}) _stats =
      (followers: 0, following: 0, posts: 0);

  bool get _isSelf =>
      _myAuthId != null && _myAuthId!.isNotEmpty && _myAuthId == widget.authId;

  @override
  void initState() {
    super.initState();
    final cached = ref.read(followingMapProvider)[widget.authId];
    _following = widget.initialFollowing ?? cached ?? false;
    if (_following) {
      _stats = (followers: 1, following: 0, posts: 0);
    }
    if (widget.initialFollowing != null && cached != widget.initialFollowing) {
      Future.microtask(() {
        if (mounted) {
          ref.read(followingMapProvider.notifier).seedStatus(widget.authId, widget.initialFollowing!);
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
        repo.fetchAuthorStories(
          widget.authId,
          authorName: widget.displayName,
        ),
      ]);
      if (!mounted) return;
      final user = results[0] as models.Document?;
      final displayName =
          (user?.data['displayName'] as String?) ?? widget.displayName;
      final avatarFileId = (user?.data['avatarFileId'] as String?) ?? '';
      final fetched = results[6] as StoryRing?;
      final story = fetched == null
          ? null
          : StoryRing(
              authorId: fetched.authorId,
              authorName: displayName,
              authorAvatarFileId: avatarFileId,
              items: fetched.items,
            );
      final isF = results[2] as bool;
      final rawStats = results[3] as ({int followers, int following, int posts});
      final adjustedFollowers = isF && rawStats.followers == 0 ? 1 : rawStats.followers;
      setState(() {
        _user = user;
        _posts = results[1] as List<FeedPost>;
        _following = isF;
        _stats = (followers: adjustedFollowers, following: rawStats.following, posts: rawStats.posts);
        _myRole = (results[4] as String?) ?? '';
        _myAuthId = results[5] as String?;
        _story = story;
        _hasMorePosts = _posts.length >= 6;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMorePosts() async {
    if (_loadingMorePosts || !_hasMorePosts || _posts.isEmpty) return;
    setState(() => _loadingMorePosts = true);
    try {
      final extra = await ref.read(socialRepositoryProvider).loadUserPosts(
            widget.authId,
            limit: 6,
            cursor: _posts.last.id,
            fallbackName: widget.displayName,
          );
      if (!mounted) return;
      final seen = _posts.map((p) => p.id).toSet();
      final add = extra.where((p) => seen.add(p.id)).toList();
      setState(() {
        _posts = [..._posts, ...add];
        _hasMorePosts = add.length >= 6;
      });
    } catch (_) {
      if (mounted) setState(() => _hasMorePosts = false);
    } finally {
      if (mounted) setState(() => _loadingMorePosts = false);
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

  Future<void> _openStory() async {
    final ring = _story;
    if (ring == null || ring.items.isEmpty) return;
    await showStoryViewer(
      context,
      rings: [ring],
      initialRing: 0,
      repo: ref.read(socialRepositoryProvider),
      onToggleLike: (before) =>
          ref.read(socialRepositoryProvider).toggleLike(before),
      onViewed: (id) => ref.read(storySeenProvider.notifier).mark(id),
      onOpenProfile: (_) {
        if (Navigator.of(context).canPop()) Navigator.of(context).pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(socialRepositoryProvider);
    final user = _user;
    final avatarUrl = user != null ? repo.avatarUrl(user.data['avatarFileId'] as String?) : '';
    final displayName = (user?.data['displayName'] as String?) ?? widget.displayName;
    final role = (user?.data['role'] as String?) ?? '';
    final bio = user?.data['bio'] as String?;
    final occupation = user?.data['occupation'] as String?;
    final education = user?.data['education'] as String?;
    final interests = ((user?.data['interests'] as List?) ?? []).cast<String>();
    // Only boys can start calls (they pay). Never for your own profile.
    final canCall = AppEnv.enablePrivateCalls &&
        !_isSelf &&
        _myRole == 'boy' &&
        role == 'girl';

    final vox = context.amoraliv;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: _loading
          ? SafeArea(child: AmoraLivProfileShimmer())
          : NestedScrollView(
              headerSliverBuilder: (_, _) => [
                SliverAppBar(
                  pinned: true,
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                  foregroundColor: vox.ink,
                  elevation: 0,
                  leadingWidth: amoraAppBarLeadingWidth(context),
                  leading: AmoraLivBackButton(),
                  title: Text(
                    _isSelf ? 'Your profile' : displayName,
                    style: TextStyle(
                      color: vox.ink,
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                      letterSpacing: -0.3,
                    ),
                  ),
                  actions: [
                    if (!_isSelf)
                      IconButton(
                        icon: Icon(LucideIcons.ellipsisVertical, size: 20),
                        onPressed: () => _showMore(context),
                      ),
                  ],
                ),
              ],
              body: RefreshIndicator(
                onRefresh: _load,
                child: NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n.metrics.pixels >= n.metrics.maxScrollExtent - 420) {
                      _loadMorePosts();
                    }
                    return false;
                  },
                  child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: _identity(
                        avatarUrl,
                        displayName,
                        bio,
                        occupation,
                        education,
                        interests,
                        canCall,
                        user,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(20, 4, 20, 10),
                        child: Text(
                          _isSelf ? 'Your posts' : 'Posts',
                          style: TextStyle(
                            color: vox.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    if (_posts.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: AmoraLivEmptyState(
                          icon: LucideIcons.image,
                          title: 'No posts yet',
                          subtitle: _isSelf
                              ? 'Share a photo from the Feed tab to see it here.'
                              : 'When they share a photo, it will appear here.',
                        ),
                      )
                    else
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(1, 1, 1, 8),
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 2,
                            crossAxisSpacing: 2,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (_, i) => _postTile(_posts[i], repo),
                            childCount: _posts.length,
                          ),
                        ),
                      ),
                    if (_loadingMorePosts)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.2),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                ),
              ),
            ),
    );
  }

  Widget _identity(
    String avatarUrl,
    String displayName,
    String? bio,
    String? occupation,
    String? education,
    List<String> interests,
    bool canCall,
    models.Document? user,
  ) {
    final lastRaw = user?.data['lastActiveAt'] as String?;
    final lastAt = lastRaw == null || lastRaw.isEmpty
        ? null
        : DateTime.tryParse(lastRaw)?.toUtc();
    final presence = PresenceKind.resolve(
      presenceStatus: user?.data['presenceStatus'] as String?,
      lastActiveAt: lastAt,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StoryAvatarRing(
                size: 92,
                displayName: displayName,
                imageUrl: avatarUrl.isNotEmpty ? avatarUrl : null,
                hasStory: _story != null,
                seen: _isSelf
                    ? false
                    : ref.watch(storySeenProvider).contains(widget.authId),
                presence: presence,
                showPresenceDot: !_isSelf,
                fallback: _initials(displayName),
                onTap: _story != null ? _openStory : null,
              ),
              SizedBox(width: 20),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _stat(_stats.posts, 'Posts'),
                    _stat(_stats.followers, 'Followers'),
                    _stat(_stats.following, 'Following'),
                  ],
                ),
              ),
            ],
          ),
          if (!_isSelf && presence == PresenceKind.online) ...[
            SizedBox(height: 8),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: presence.dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: 6),
                Text(
                  presence.label,
                  style: TextStyle(
                    color: presence.dotColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ],
          SizedBox(height: 16),
          Row(
            children: [
              Flexible(
                child: Text(
                  displayName,
                  style: TextStyle(
                    color: context.amoraliv.ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
          UserBadgeRow(
            purchaseBadgeLabel:
                (user?.data['purchaseBadgeLabel'] as String?) ?? '',
            purchaseBadgeColor:
                (user?.data['purchaseBadgeColor'] as String?) ?? '#f12cce',
            purchaseBadgeImageFileId:
                (user?.data['purchaseBadgeImageFileId'] as String?) ?? '',
          ),
          if (!_isSelf &&
              (user?.data['resellerStatus'] as String?) == 'approved') ...[
            SizedBox(height: 8),
            ResellerChip(),
            SizedBox(height: 4),
            Text(
              'Sells coins. Chat to agree a rate, then they send coins to you.',
              style: TextStyle(
                color: context.amoraliv.muted,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ],
          if (occupation != null && occupation.isNotEmpty) ...[
            SizedBox(height: 4),
            Row(
              children: [
                Icon(LucideIcons.briefcase, size: 12, color: context.amoraliv.muted),
                SizedBox(width: 4),
                Flexible(
                  child: Text(
                    occupation,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: context.amoraliv.subtle,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
          if (education != null && education.isNotEmpty) ...[
            SizedBox(height: 4),
            Row(
              children: [
                Icon(LucideIcons.graduationCap,
                    size: 12, color: context.amoraliv.muted),
                SizedBox(width: 4),
                Flexible(
                  child: Text(
                    education,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: context.amoraliv.subtle,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
          if (bio != null && bio.isNotEmpty) ...[
            SizedBox(height: 8),
            Text(
              bio,
              style: TextStyle(
                  color: context.amoraliv.subtle, fontSize: 14, height: 1.4),
            ),
          ],
          if (interests.isNotEmpty) ...[
            SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in interests)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.brandIndigo.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      tag,
                      style: TextStyle(
                        color: AppColors.brandIndigo,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (_isSelf) ...[
            SizedBox(height: 12),
            Text(
              'Open Profile in the tab for stories, posts, and studio tools.',
              style: TextStyle(
                color: context.amoraliv.muted,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ] else ...[
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final isFollow = ref.watch(followingMapProvider)[widget.authId] ?? _following;
                      return _actionButton(
                        filled: !isFollow,
                        label: isFollow ? 'Following' : 'Follow',
                        icon:
                            isFollow ? LucideIcons.check : LucideIcons.userPlus,
                        color: AppColors.brandIndigo,
                        onTap: _toggleFollow,
                      );
                    },
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: _actionButton(
                    filled: false,
                    label: 'Message',
                    icon: LucideIcons.messageCircle,
                    color: AppColors.brandPink,
                    onTap: () {
                      ChatRepository.registerChatPeer(
                        authId: widget.authId,
                        displayName: displayName,
                        avatarUrl: avatarUrl.isNotEmpty ? avatarUrl : null,
                      );
                      Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => ChatThreadScreen(
                          otherAuthId: widget.authId,
                          otherDisplayName: displayName,
                        ),
                      ));
                    },
                  ),
                ),
                if (canCall) ...[
                  SizedBox(width: 8),
                  _iconOnlyAction(
                    icon: LucideIcons.phone,
                    color: AppColors.brandTeal,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => OutgoingCallScreen(
                        calleeAuthId: widget.authId,
                        calleeName: displayName,
                        kind: 'audio',
                      ),
                    )),
                  ),
                ],
              ],
            ),
            if ((user?.data['resellerStatus'] as String?) == 'approved') ...[
              SizedBox(height: 8),
              _actionButton(
                filled: true,
                label: 'Request coins',
                icon: LucideIcons.coins,
                color: AppColors.brandAccent,
                onTap: () {
                  ChatRepository.registerChatPeer(
                    authId: widget.authId,
                    displayName: displayName,
                    avatarUrl: avatarUrl.isNotEmpty ? avatarUrl : null,
                  );
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ChatThreadScreen(
                      otherAuthId: widget.authId,
                      otherDisplayName: displayName,
                      initialDraft:
                          'Hi, I want to buy coins. What rate can you offer?',
                    ),
                  ));
                },
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _stat(int value, String label) {
    final vox = context.amoraliv;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _formatCount(value),
          style: TextStyle(
            color: vox.ink,
            fontSize: 19,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),
        SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(color: vox.muted, fontSize: 12, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  String _formatCount(int n) {
    if (n < 1000) return '$n';
    if (n < 1000000) return '${(n / 1000).toStringAsFixed(n < 10000 ? 1 : 0)}K';
    return '${(n / 1000000).toStringAsFixed(1)}M';
  }

  Widget _actionButton({
    required bool filled,
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: filled
          ? const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.all(Radius.circular(12)),
            )
          : BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: const BorderRadius.all(Radius.circular(12)),
            ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: filled ? Colors.white : color),
              SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: filled ? Colors.white : color,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  Widget _iconOnlyAction({required IconData icon, required Color color, required VoidCallback onTap}) {
    return Material(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          child: Icon(icon, size: 17, color: color),
        ),
      ),
    );
  }

  Widget _postTile(FeedPost post, SocialRepository repo) {
    return GestureDetector(
      onTap: () => _openPost(post),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CachedNetworkImage(
            imageUrl: repo.postImageUrl(post.imageFileId),
            fit: BoxFit.cover,
            errorWidget: (_, _, _) =>
                Container(color: AppColors.inputFill),
            placeholder: (_, _) => Container(color: AppColors.inputFill),
          ),
          if (post.likeCount > 0 || post.commentCount > 0)
            Positioned(
              left: 4,
              bottom: 4,
              right: 4,
              child: Row(
                children: [
                  if (post.likeCount > 0) ...[
                    Icon(LucideIcons.heart,
                        size: 11, color: Colors.white),
                    SizedBox(width: 3),
                    Text(
                      '${post.likeCount}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        shadows: [Shadow(blurRadius: 4, color: context.amoraliv.muted)],
                      ),
                    ),
                    SizedBox(width: 8),
                  ],
                  if (post.commentCount > 0) ...[
                    Icon(LucideIcons.messageCircle,
                        size: 11, color: Colors.white),
                    SizedBox(width: 3),
                    Text(
                      '${post.commentCount}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        shadows: [Shadow(blurRadius: 4, color: context.amoraliv.muted)],
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openPost(FeedPost post, {bool focusComments = false}) async {
    final updated = await showPostViewer(
      context,
      post: post,
      focusComments: focusComments,
      onToggleLike: (before) async {
        final reconciled =
            await ref.read(socialRepositoryProvider).toggleLike(before);
        if (!mounted) return reconciled;
        final i = _posts.indexWhere((x) => x.id == reconciled.id);
        if (i >= 0) setState(() => _posts[i] = reconciled);
        return reconciled;
      },
    );
    if (!mounted || updated == null) return;
    final idx = _posts.indexWhere((x) => x.id == updated.id);
    if (idx >= 0) setState(() => _posts[idx] = updated);
  }

  void _showMore(BuildContext context) {
    final vox = context.amoraliv;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: vox.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 8),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(color: vox.border, borderRadius: BorderRadius.circular(999)),
            ),
            SizedBox(height: 8),
            ListTile(
              leading: Icon(LucideIcons.flag, color: AppColors.brandPink),
              title: Text('Report', style: TextStyle(color: vox.ink, fontWeight: FontWeight.w700)),
              onTap: () async {
                Navigator.pop(context);
                final ok = await showModalBottomSheet<bool>(
                  context: this.context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (_) => ReportUserSheet(
                    targetAuthId: widget.authId,
                    targetDisplayName: widget.displayName,
                  ),
                );
                if (!mounted || ok != true) return;
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Report submitted. Thank you for keeping AmoraLiv safe.',
                    ),
                  ),
                );
              },
            ),
            ListTile(
              leading: Icon(LucideIcons.userX, color: vox.subtle),
              title: Text('Block', style: TextStyle(color: vox.ink, fontWeight: FontWeight.w700)),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(this.context).showSnackBar(
                  SnackBar(content: Text('You will not see this user anymore.')),
                );
              },
            ),
            SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    final initials = parts.isEmpty
        ? '?'
        : (parts.length == 1
            ? parts.first.characters.first
            : '${parts.first.characters.first}${parts.last.characters.first}');
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.brandPink,
            AppColors.brandIndigo,
            AppColors.brandCyan,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        initials.toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 26,
          letterSpacing: -0.5,
        ),
      ),
    );
  }
}
