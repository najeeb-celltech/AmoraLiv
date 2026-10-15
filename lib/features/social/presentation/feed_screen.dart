import 'package:appwrite/appwrite.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../../../core/widgets/current_user_avatar.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../wallet/presentation/wallet_providers.dart';
import '../../wallet/presentation/wallet_screen.dart';
import '../data/social_repository.dart';
import 'create_post_screen.dart';
import 'profile_view_screen.dart';
import 'social_providers.dart';
import '../../live/data/live_repository.dart';

import '../../leaderboard/presentation/leaderboard_screen.dart';
import '../../notifications/presentation/notification_bell_button.dart';
import 'creator_search_screen.dart';
import '../../live/presentation/live_swipe_screen.dart';
import '../../live/presentation/live_mini_player_service.dart';
import '../../live/presentation/live_providers.dart';

class FeedScreen extends ConsumerStatefulWidget {
  final int initialScopeIndex;
  const FeedScreen({super.key, this.initialScopeIndex = 0});
  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen> {
  static const _pageSize = 8;
  static const _scopes = ['explore', 'following', 'trending'];

  List<FeedPost> _posts = [];
  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _cursor;
  String? _error;
  RealtimeSubscription? _postsSub;
  int _coinBalance = 0;
  int _scopeIndex = 0;
  final _scroll = ScrollController();

  String get _scope => _scopes[_scopeIndex];

  @override
  void initState() {
    super.initState();
    _scopeIndex = widget.initialScopeIndex.clamp(0, _scopes.length - 1);
    _scroll.addListener(_onScroll);
    _hydrateCache();
    _refresh();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadMe();
      _listenRealtime();
    });
  }

  void _hydrateCache() {
    final cached = ref.read(socialRepositoryProvider).peekFeed(_scope);
    if (cached == null) return;
    _posts = cached.posts;
    _cursor = cached.nextCursor;
    _hasMore = cached.nextCursor != null;
    _loading = false;
  }

  Future<void> _loadMe() async {
    try {
      final wallet = await ref.read(walletRepositoryProvider).loadWallet();
      if (mounted) {
        setState(() {
          _coinBalance = wallet.coinBalance;
        });
      }
    } catch (_) {}
  }

  void _listenRealtime() {
    try {
      _postsSub =
          ref.read(socialRepositoryProvider).subscribePosts();
      _postsSub!.stream.listen((msg) {
        if (!mounted) return;
        final events = msg.events;
        final payload = msg.payload;
        final id = payload['\$id'] as String?;
        if (id == null) return;
        if (events.any((e) => e.contains('.create'))) {
          _refresh(force: true);
          return;
        }
        final idx = _posts.indexWhere((p) => p.id == id);
        if (idx < 0) return;
        if (events.any((e) => e.contains('.delete'))) {
          setState(() => _posts.removeAt(idx));
          return;
        }
        final likes = (payload['likeCount'] as num?)?.toInt();
        final comments = (payload['commentCount'] as num?)?.toInt();
        if (likes == null && comments == null) return;
        setState(() {
          _posts[idx] = _posts[idx].copyWith(
            likeCount: likes != null
                ? likes.clamp(0, 1 << 30)
                : _posts[idx].likeCount,
            commentCount: comments != null
                ? comments.clamp(0, 1 << 30)
                : _posts[idx].commentCount,
          );
        });
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _postsSub?.close();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _loadingMore || _loading) return;
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 480) {
      _loadMore();
    }
  }

  Future<void> _refresh({bool force = false}) async {
    final repo = ref.read(socialRepositoryProvider);
    if (!force) {
      final cached = repo.peekFeed(_scope);
      if (cached != null) {
        if (mounted) {
          setState(() {
            _posts = cached.posts;
            _cursor = cached.nextCursor;
            _hasMore = cached.nextCursor != null;
            _loading = false;
            _error = null;
          });
        }
        return;
      }
    }
    final keepPosts = _posts.isNotEmpty;
    setState(() {
      _loading = !keepPosts;
      _loadingMore = false;
      _hasMore = true;
      _cursor = null;
      if (!keepPosts) _posts = [];
    });
    try {
      final snap = await repo.fetchHome(
        scope: _scope,
        limit: _pageSize,
        force: force,
      );
      if (!mounted) return;
      setState(() {
        _posts = snap.posts;
        _cursor = snap.nextCursor;
        _hasMore = snap.nextCursor != null;
        _error = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_hasMore &&
            _scroll.hasClients &&
            _scroll.position.maxScrollExtent < 120) {
          _loadMore();
        }
      });
    } catch (e) {
      if (mounted && _posts.isEmpty) {
        setState(() => _error = 'Could not load the feed. Pull to retry.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _cursor == null) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref.read(socialRepositoryProvider).fetchFeed(
            scope: _scope,
            cursor: _cursor,
            limit: _pageSize,
          );
      if (!mounted) return;
      final seen = _posts.map((p) => p.id).toSet();
      final extra = page.posts.where((p) => seen.add(p.id)).toList();
      setState(() {
        _posts = [..._posts, ...extra];
        _cursor = page.nextCursor;
        _hasMore = page.nextCursor != null && extra.isNotEmpty;
      });
    } catch (_) {
      if (mounted) setState(() => _hasMore = false);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _openPost(FeedPost p) async {
    // Build a LiveRoom from the post so the full live screen UI is shown.
    // zegoRoomId is intentionally empty - the engine safely skips Zego init
    // for viewers when zegoRoomId is empty, and shows the fallback image instead.
    final hash = p.id.hashCode.abs();
    final views = (p.likeCount * 9 + p.commentCount * 14 + (hash % 350) + 120);
    final diamonds = ref.read(roomDiamondsMapProvider)[p.id] ?? p.diamondCount;
    final room = LiveRoom(
      id: p.id,
      hostId: p.authorId,
      hostName: p.authorName,
      hostAvatarFileId: p.authorAvatarFileId,
      title: p.caption.isNotEmpty ? p.caption : '${p.authorName}\u2019s Live',
      mode: 'solo',
      status: 'live',
      zegoRoomId: '',   // empty -> viewer skips Zego, shows fallback image
      viewerCount: views,
      coHostIds: const [],
      startedAt: p.createdAt,
      diamondCount: diamonds,
    );
    final dummyRooms = [
      room,
      LiveRoom(id: 'dummy1', hostId: 'h1', hostName: 'Emma', hostAvatarFileId: '', title: 'Emma Live', mode: 'solo', status: 'live', zegoRoomId: '', viewerCount: 1205, coHostIds: const [], startedAt: DateTime.now().toIso8601String(), avatarAsset: 'assets/images/live/avatar_diana.jpg', assetFallback: 'assets/images/live/explore_lake.jpg', diamondCount: 12500),
      LiveRoom(id: 'dummy2', hostId: 'h2', hostName: 'Liam', hostAvatarFileId: '', title: 'Liam Live', mode: 'solo', status: 'live', zegoRoomId: '', viewerCount: 890, coHostIds: const [], startedAt: DateTime.now().toIso8601String(), avatarAsset: 'assets/images/live/avatar_paul.jpg', assetFallback: 'assets/images/live/live_onboard_bg.jpg', diamondCount: 8900),
      LiveRoom(id: 'dummy3', hostId: 'h3', hostName: 'Olivia', hostAvatarFileId: '', title: 'Olivia Live', mode: 'solo', status: 'live', zegoRoomId: '', viewerCount: 3400, coHostIds: const [], startedAt: DateTime.now().toIso8601String(), avatarAsset: 'assets/images/live/live_host_03.jpg', assetFallback: 'assets/images/live/explore_lake.jpg', diamondCount: 34000),
    ];
    LiveMiniPlayerService.instance.close();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LiveSwipeScreen(rooms: dummyRooms, initialIndex: 0),
      ),
    );
  }

  Future<void> _createPost({bool asStory = false}) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CreatePostScreen(asStory: asStory)),
    );
    if (created == true) _refresh(force: true);
  }

  String get _emptyTitle => switch (_scope) {
        'following' => 'No posts from people you follow',
        'trending' => 'Nothing trending yet',
        _ => 'No posts to explore',
      };

  String get _emptySubtitle => switch (_scope) {
        'following' => 'Follow people to see their photos here.',
        'trending' => 'Posts with the most likes show up here.',
        _ => 'Pull to refresh for a new random mix.',
      };

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(feedRefreshTickProvider, (prev, next) {
      if (prev != next) _refresh(force: true);
    });
    ref.listen<int>(walletRefreshTickProvider, (_, _) => _loadMe());
    final repo = ref.read(socialRepositoryProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        top: true,
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(14, 6, 14, 6),
              child: SizedBox(
                height: 44,
                child: Row(
                  children: [
                    // 1. User profile avatar (tapping opens Profile screen)
                    const CurrentUserAvatar(),
                    const SizedBox(width: 8),

                    // 2. Coin Balance Pill matching reference
                    TapBounce(
                      onTap: () => openWalletScreen(context, ref),
                      child: Container(
                        height: 28,
                        padding: const EdgeInsets.fromLTRB(4, 2, 3, 2),
                        decoration: BoxDecoration(
                          color: context.isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF1F2F6),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Gold Coin Icon
                            Container(
                              width: 15,
                              height: 15,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFFFFC700),
                              ),
                              child: Center(
                                child: Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFE6A800),
                                      width: 1.0,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),

                            // Coin balance text
                            Text(
                              '$_coinBalance',
                              style: TextStyle(
                                color: context.isDark ? Colors.white : const Color(0xFF1E1E1E),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(width: 6),

                            // Pink plus button to add coins (navigates to Coins page)
                            TapBounce(
                              key: const Key('feed_coin_plus_button'),
                              onTap: () => openWalletScreen(context, ref),
                              child: Container(
                                width: 19,
                                height: 19,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.add_rounded,
                                  size: 13,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const Spacer(),

                    if (_scope == 'following') ...[
                      // 3. Search Icon
                      const HeaderSearchButton(),
                      const SizedBox(width: 2),

                      // 4. Leaderboard Icon
                      const LeaderboardButton(),
                      const SizedBox(width: 2),
                    ],

                    // 5. Notification Icon
                    const NotificationBellButton(),
                  ],
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: Color(0xFFFA22CC),
                onRefresh: () => _refresh(force: true),
                child: CustomScrollView(
                  controller: _scroll,
                  physics: AlwaysScrollableScrollPhysics(),
                  slivers: [
                    if (_loading && _posts.isEmpty)
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(2, 2, 2, 8),
                        sliver: _FeedGridShimmer(),
                      )
                    else if (_posts.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: AmoraLivEmptyState(
                          icon: Iconsax.gallery,
                          title: _error ?? _emptyTitle,
                          subtitle: _error != null
                              ? 'Check your connection and pull down to retry.'
                              : _emptySubtitle,
                          actionLabel: 'Create post',
                          onAction: _createPost,
                        ),
                      )
                    else ...[
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(2, 2, 2, 4),
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 3,
                            mainAxisSpacing: 3,
                            childAspectRatio: 0.65,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) {
                              final p = _posts[i];
                              return _FeedGridCard(
                                post: p,
                                repo: repo,
                                onTap: () => _openPost(p),
                                onOpenProfile: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ProfileViewScreen(
                                        authId: p.authorId,
                                        displayName: p.authorName,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                            childCount: _posts.length,
                          ),
                        ),
                      ),
                      if (_loadingMore || _hasMore)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(top: 14, bottom: 96),
                            child: Center(
                              child: _loadingMore
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Color(0xFFFA22CC),
                                      ),
                                    )
                                  : SizedBox(height: 8),
                            ),
                          ),
                        )
                      else
                        SliverToBoxAdapter(
                          child: SizedBox(height: 96),
                        ),
                    ],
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


class _FeedGridCard extends ConsumerWidget {
  final FeedPost post;
  final SocialRepository repo;
  final VoidCallback onTap;
  final VoidCallback onOpenProfile;

  const _FeedGridCard({
    required this.post,
    required this.repo,
    required this.onTap,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Deterministic view & diamond counts matching reference screenshot (e.g. 350, 210, 12000, 8500)
    final hash = post.id.hashCode.abs();
    final views = (post.likeCount * 9 + post.commentCount * 14 + (hash % 350) + 120);
    final diamonds = ref.watch(roomDiamondsMapProvider)[post.id] ?? post.diamondCount;

    final avatar = post.authorAvatarFileId.isNotEmpty
        ? repo.avatarUrl(post.authorAvatarFileId)
        : null;
    final initial = post.authorName.trim().isEmpty
        ? '?'
        : post.authorName.trim().characters.first.toUpperCase();

    final shimmerBase =
        context.isDark ? Color(0xFF2A2740) : Color(0xFFE8E8ED);
    final shimmerHighlight =
        context.isDark ? Color(0xFF3A3654) : Color(0xFFF7F7FA);

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Full-bleed background photo
            CachedNetworkImage(
              imageUrl: repo.postImageUrl(post.imageFileId),
              fit: BoxFit.cover,
              placeholder: (_, _) => Shimmer.fromColors(
                baseColor: shimmerBase,
                highlightColor: shimmerHighlight,
                child: Container(color: context.amoraliv.border),
              ),
              errorWidget: (_, _, _) => Container(
                color: Color(0xFF2A2740),
                child: Icon(Icons.image_not_supported_outlined, color: Colors.white38),
              ),
            ),

            // 2. Top-left viewer pill
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.remove_red_eye_outlined,
                      size: 11.5,
                      color: Colors.white,
                      shadows: const [
                        Shadow(color: Colors.black26, blurRadius: 2),
                      ],
                    ),
                    SizedBox(width: 3.5),
                    Text(
                      '$views',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0,
                        shadows: const [
                          Shadow(color: Colors.black26, blurRadius: 2),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 3. Subtle bottom gradient overlay for readability
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 72,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.68),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // 4. Bottom-left creator avatar, bold name, and diamond count
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Creator Avatar
                  GestureDetector(
                    onTap: onOpenProfile,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                      ),
                      child: ClipOval(
                        child: avatar == null
                            ? Container(
                                color: Color(0xFF333333),
                                alignment: Alignment.center,
                                child: Text(
                                  initial,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
                            : CachedNetworkImage(
                                imageUrl: avatar,
                                fit: BoxFit.cover,
                                errorWidget: (_, _, _) => Container(
                                  color: Color(0xFF333333),
                                  alignment: Alignment.center,
                                  child: Text(
                                    initial,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                  SizedBox(width: 6),

                  // Name and Diamond points
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: onOpenProfile,
                          child: Text(
                            post.authorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              shadows: [
                                Shadow(color: context.amoraliv.ink, blurRadius: 4),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 1.5),
                        Row(
                          children: [
                            const Text(
                              '💎',
                              style: TextStyle(fontSize: 9.5),
                            ),
                            SizedBox(width: 3),
                            Text(
                              '$diamonds',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.92),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                                shadows: [
                                  Shadow(color: context.amoraliv.ink, blurRadius: 4),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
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
}

class _FeedGridShimmer extends StatelessWidget {
  const _FeedGridShimmer();

  @override
  Widget build(BuildContext context) {
    final shimmerBase =
        context.isDark ? Color(0xFF2A2740) : Color(0xFFE8E8ED);
    final shimmerHighlight =
        context.isDark ? Color(0xFF3A3654) : Color(0xFFF7F7FA);

    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 3,
        mainAxisSpacing: 3,
        childAspectRatio: 0.65,
      ),
      delegate: SliverChildBuilderDelegate(
        (_, _) => Shimmer.fromColors(
          baseColor: shimmerBase,
          highlightColor: shimmerHighlight,
          child: Container(
            color: context.amoraliv.border,
          ),
        ),
        childCount: 4,
      ),
    );
  }
}




