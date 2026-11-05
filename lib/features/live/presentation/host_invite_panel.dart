import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/tap_bounce.dart';
import '../data/live_repository.dart';

class _InviteCreatorItem {
  final String id;
  final String name;
  final String avatarUrl;
  final String? assetFallback;
  final String? avatarAsset;
  final int viewers;
  final int diamonds;
  final bool isSample;

  const _InviteCreatorItem({
    required this.id,
    required this.name,
    required this.avatarUrl,
    this.assetFallback,
    this.avatarAsset,
    required this.viewers,
    required this.diamonds,
    this.isSample = false,
  });
}

const _sampleFollowingCreators = [
  _InviteCreatorItem(
    id: 'sample_emma',
    name: 'Emma Wilson',
    avatarUrl:
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=600&q=80',
    assetFallback: 'assets/images/live/live_host_01.jpg',
    avatarAsset: 'assets/images/live/avatar_diana.jpg',
    viewers: 350,
    diamonds: 1500,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_john',
    name: 'John Smith',
    avatarUrl:
        'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=600&q=80',
    assetFallback: 'assets/images/live/live_host_02.jpg',
    avatarAsset: 'assets/images/live/avatar_paul.jpg',
    viewers: 580,
    diamonds: 2300,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_sarah',
    name: 'Sarah Jenkins',
    avatarUrl:
        'https://images.unsplash.com/photo-1517841905240-472988babdf9?auto=format&fit=crop&w=600&q=80',
    assetFallback: 'assets/images/live/live_host_03.jpg',
    avatarAsset: 'assets/images/live/avatar_diana.jpg',
    viewers: 210,
    diamonds: 980,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_michael',
    name: 'Michael Chang',
    avatarUrl:
        'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=600&q=80',
    assetFallback: 'assets/images/live/live_host_04.jpg',
    avatarAsset: 'assets/images/live/avatar_paul.jpg',
    viewers: 920,
    diamonds: 3450,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_chloe',
    name: 'Chloe Bennett',
    avatarUrl:
        'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=600&q=80',
    assetFallback: 'assets/images/live/live_host_05.jpg',
    avatarAsset: 'assets/images/live/avatar_diana.jpg',
    viewers: 440,
    diamonds: 1820,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_david',
    name: 'David Miller',
    avatarUrl:
        'https://images.unsplash.com/photo-1492562080023-ab3db95bfbce?auto=format&fit=crop&w=600&q=80',
    assetFallback: 'assets/images/live/live_host_06.jpg',
    avatarAsset: 'assets/images/live/avatar_paul.jpg',
    viewers: 670,
    diamonds: 2900,
    isSample: true,
  ),
];

const _sampleForYouCreators = [
  _InviteCreatorItem(
    id: 'sample_sophia',
    name: 'Sophia Martinez',
    avatarUrl:
        'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?auto=format&fit=crop&w=600&q=80',
    assetFallback: 'assets/images/live/creator_media_01.jpg',
    avatarAsset: 'assets/images/live/avatar_diana.jpg',
    viewers: 820,
    diamonds: 4120,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_lucas',
    name: 'Lucas Rossi',
    avatarUrl:
        'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?auto=format&fit=crop&w=600&q=80',
    assetFallback: 'assets/images/live/creator_media_02.jpg',
    avatarAsset: 'assets/images/live/avatar_paul.jpg',
    viewers: 650,
    diamonds: 2890,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_aria',
    name: 'Aria Taylor',
    avatarUrl:
        'https://images.unsplash.com/photo-1529626455594-4ff0802cfb7e?auto=format&fit=crop&w=600&q=80',
    assetFallback: 'assets/images/live/creator_media_03.jpg',
    avatarAsset: 'assets/images/live/avatar_diana.jpg',
    viewers: 490,
    diamonds: 1940,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_liam',
    name: 'Liam Vance',
    avatarUrl:
        'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=600&q=80',
    assetFallback: 'assets/images/live/creator_media_04.jpg',
    avatarAsset: 'assets/images/live/avatar_paul.jpg',
    viewers: 370,
    diamonds: 1610,
    isSample: true,
  ),
];

class HostInvitePanel extends StatefulWidget {
  final LiveRepository repo;
  final String roomId;
  final Set<String> alreadyOnStage;
  final ValueChanged<LiveUserHit> onInvited;
  final VoidCallback onClose;

  const HostInvitePanel({
    super.key,
    required this.repo,
    required this.roomId,
    required this.alreadyOnStage,
    required this.onInvited,
    required this.onClose,
  });

  @override
  State<HostInvitePanel> createState() => _HostInvitePanelState();
}

class _HostInvitePanelState extends State<HostInvitePanel> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  bool _loading = false;
  String? _error;
  String _invitingId = '';
  final Set<String> _invitedIds = {};
  String _selectedTab = 'Following';
  bool _isSearching = false;

  List<_InviteCreatorItem> _followingList = _sampleFollowingCreators;
  List<_InviteCreatorItem> _forYouList = _sampleForYouCreators;
  List<LiveUserHit> _hits = const [];

  @override
  void initState() {
    super.initState();
    _loadCreators();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _loadCreators() async {
    try {
      final res = await widget.repo.listRooms(scope: 'explore');
      final repoCreators = res.rooms
          .where((r) =>
              r.hostId.isNotEmpty &&
              !widget.alreadyOnStage.contains(r.hostId))
          .map((r) => _InviteCreatorItem(
                id: r.hostId,
                name: r.hostName,
                avatarUrl: r.hostAvatarFileId.isNotEmpty
                    ? widget.repo.avatarUrl(r.hostAvatarFileId)
                    : '',
                assetFallback: 'assets/images/live/explore_lake.jpg',
                avatarAsset: 'assets/images/live/avatar_paul.jpg',
                viewers: r.viewerCount,
                diamonds: r.diamondCount ?? 0,
              ))
          .toList();

      if (mounted && repoCreators.isNotEmpty) {
        setState(() {
          _followingList = [
            ...repoCreators,
            ..._sampleFollowingCreators
                .where((s) => !repoCreators.any((r) => r.id == s.id)),
          ];
          _forYouList = [
            ...repoCreators.reversed,
            ..._sampleForYouCreators
                .where((s) => !repoCreators.any((r) => r.id == s.id)),
          ];
        });
      }
    } catch (_) {}
  }

  void _onQueryChanged(String raw) {
    _debounce?.cancel();
    final q = raw.trim();
    if (q.isEmpty) {
      setState(() {
        _hits = const [];
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() => _loading = true);
    _debounce = Timer(const Duration(milliseconds: 280), () => _search(q));
  }

  Future<void> _search(String q) async {
    try {
      final hits = await widget.repo.searchUsers(q);
      if (!mounted || _ctrl.text.trim() != q) return;
      setState(() {
        _hits = hits;
        _error = null;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || _ctrl.text.trim() != q) return;
      setState(() {
        _error = 'Could not search people.';
        _loading = false;
      });
    }
  }

  Future<void> _inviteItem(_InviteCreatorItem u) async {
    if (_invitingId.isNotEmpty) return;
    if (widget.alreadyOnStage.contains(u.id)) return;
    if (_invitedIds.contains(u.id)) return;

    setState(() {
      _invitingId = u.id;
      _invitedIds.add(u.id);
    });

    try {
      if (!u.isSample) {
        await widget.repo.inviteToStage(widget.roomId, u.id);
      }
      if (!mounted) return;
      widget.onInvited(
        LiveUserHit(
          authId: u.id,
          displayName: u.name,
          avatarFileId: u.avatarUrl,
        ),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Invited ${u.name} to live'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      setState(() => _invitedIds.remove(u.id));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            msg.contains('stage_full')
                ? 'This live is full (4 people).'
                : 'Could not invite ${u.name}.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _invitingId = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final double sheetHeight = MediaQuery.sizeOf(context).height * 0.72;

    return Material(
      color: Colors.transparent,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: GestureDetector(
              onTap: widget.onClose,
              behavior: HitTestBehavior.opaque,
              child: const SizedBox.expand(),
            ),
          ),
          Container(
            height: sheetHeight,
            padding: const EdgeInsets.fromLTRB(3, 10, 3, 0),
            decoration: const BoxDecoration(
              color: Color(0xFF0F0E17),
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Column(
              children: [
                // 1. Drag handle
                Center(
                  child: GestureDetector(
                    onTap: widget.onClose,
                    child: Container(
                      width: 42,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 2. Top Header Bar: Following and For You placed horizontally on top of container sections
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Center(
                            child: TapBounce(
                              onTap: () {
                                setState(() => _selectedTab = 'Following');
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  'Following',
                                  style: TextStyle(
                                    color: _selectedTab == 'Following'
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.50),
                                    fontSize: 16,
                                    fontWeight: _selectedTab == 'Following'
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    fontFamily: 'Roboto',
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: TapBounce(
                              onTap: () {
                                setState(() => _selectedTab = 'For You');
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  'For You',
                                  style: TextStyle(
                                    color: _selectedTab == 'For You'
                                        ? Colors.white
                                        : Colors.white.withValues(alpha: 0.50),
                                    fontSize: 16,
                                    fontWeight: _selectedTab == 'For You'
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    fontFamily: 'Roboto',
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Positioned(
                      right: 6,
                      child: TapBounce(
                        onTap: () {
                          setState(() {
                            _isSearching = !_isSearching;
                            if (_isSearching) {
                              _focus.requestFocus();
                            } else {
                              _ctrl.clear();
                              _hits = const [];
                            }
                          });
                        },
                        child: Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          child: Icon(
                            _isSearching
                                ? Icons.close_rounded
                                : LucideIcons.search,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Search field (if search is active)
                if (_isSearching) ...[
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Container(
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.15),
                          width: 1,
                        ),
                      ),
                      child: TextField(
                        controller: _ctrl,
                        focusNode: _focus,
                        onChanged: _onQueryChanged,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Search people to invite...',
                          hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.45),
                            fontSize: 14,
                          ),
                          prefixIcon: const Icon(
                            LucideIcons.search,
                            size: 18,
                            color: Colors.white54,
                          ),
                          suffixIcon: _ctrl.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded,
                                      size: 18, color: Colors.white54),
                                  onPressed: () {
                                    _ctrl.clear();
                                    _onQueryChanged('');
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                        ),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 8),

                // Creator Grid (Consistent Homepage Container Box Reference: childAspectRatio 0.65, tight spacing)
                Expanded(
                  child: _buildGridContent(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridContent() {
    if (_isSearching && _ctrl.text.trim().isNotEmpty) {
      if (_loading) {
        return const Center(
          child: CircularProgressIndicator(
            color: Color(0xFFFA22CC),
          ),
        );
      }
      if (_error != null) {
        return Center(
          child: Text(
            _error!,
            style: const TextStyle(color: Colors.white60),
          ),
        );
      }
      if (_hits.isEmpty) {
        return const Center(
          child: Text(
            'No people match that name.',
            style: TextStyle(color: Colors.white60),
          ),
        );
      }
      return GridView.builder(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(2, 0, 2, 16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 3,
          mainAxisSpacing: 3,
          childAspectRatio: 0.65,
        ),
        itemCount: _hits.length,
        itemBuilder: (context, i) {
          final u = _hits[i];
          final item = _InviteCreatorItem(
            id: u.authId,
            name: u.displayName,
            avatarUrl: widget.repo.avatarUrl(u.avatarFileId),
            assetFallback: (i % 2 == 0)
                ? 'assets/images/live/explore_lake.jpg'
                : 'assets/images/live/explore_railway.jpg',
            avatarAsset: (i % 2 == 0)
                ? 'assets/images/live/avatar_paul.jpg'
                : 'assets/images/live/avatar_diana.jpg',
            viewers: 120 + (i * 85),
            diamonds: 500 + (i * 240),
          );
          return _buildCreatorCard(item);
        },
      );
    }

    final list = _selectedTab == 'Following' ? _followingList : _forYouList;

    return GridView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 3,
        mainAxisSpacing: 3,
        childAspectRatio: 0.65,
      ),
      itemCount: list.length,
      itemBuilder: (context, i) {
        return _buildCreatorCard(list[i]);
      },
    );
  }

  /// App's consistent video container box matching the homepage (FeedGridCard / ExploreLiveCard)
  Widget _buildCreatorCard(_InviteCreatorItem creator) {
    final bool onStage = widget.alreadyOnStage.contains(creator.id);
    final bool isInvited = _invitedIds.contains(creator.id);
    final bool isInviting = _invitingId == creator.id;

    return TapBounce(
      onTap: (onStage || isInvited || isInviting)
          ? null
          : () => _inviteItem(creator),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Full-bleed background photo / video thumbnail presentation
            _buildThumbnailImage(creator),

            // 2. Subtle bottom gradient overlay for readability (height 72, identical to homepage)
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
                        Colors.black.withValues(alpha: 0.72),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // 3. Top-left viewer pill exactly matching homepage container
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.remove_red_eye_outlined,
                      size: 11.5,
                      color: Colors.white,
                      shadows: [
                        Shadow(color: Colors.black26, blurRadius: 2),
                      ],
                    ),
                    const SizedBox(width: 3.5),
                    Text(
                      '${creator.viewers}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0,
                        shadows: [
                          Shadow(color: Colors.black26, blurRadius: 2),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 4. Top-right selection / invite button
            Positioned(
              top: 8,
              right: 8,
              child: isInviting
                  ? Container(
                      width: 26,
                      height: 26,
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFA22CC),
                        shape: BoxShape.circle,
                      ),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : (isInvited || onStage)
                      ? Container(
                          width: 26,
                          height: 26,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFFFA22CC), Color(0xFF936CE0)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 16,
                          ),
                        )
                      : Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white,
                              width: 2.0,
                            ),
                          ),
                        ),
            ),

            // 5. Bottom creator details matching homepage container:
            // Circular Avatar (26x26) + Bold Name + Diamond count (💎)
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Creator Avatar
                  Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: _buildAvatarImage(creator),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // Name & Diamonds
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          creator.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Roboto',
                          ),
                        ),
                        const SizedBox(height: 1.5),
                        Row(
                          children: [
                            const Text(
                              '💎',
                              style: TextStyle(fontSize: 9.5),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${creator.diamonds}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.92),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                                fontFamily: 'Roboto',
                                shadows: const [
                                  Shadow(color: Colors.black, blurRadius: 4),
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

  Widget _buildThumbnailImage(_InviteCreatorItem creator) {
    if (creator.avatarUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: creator.avatarUrl,
        fit: BoxFit.cover,
        placeholder: (_, _) => Container(
          color: const Color(0xFF222030),
          child: const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFFFA22CC),
              ),
            ),
          ),
        ),
        errorWidget: (_, _, _) => creator.assetFallback != null
            ? Image.asset(
                creator.assetFallback!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallbackPlaceholder(creator),
              )
            : _fallbackPlaceholder(creator),
      );
    }
    if (creator.assetFallback != null) {
      return Image.asset(
        creator.assetFallback!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackPlaceholder(creator),
      );
    }
    return _fallbackPlaceholder(creator);
  }

  Widget _buildAvatarImage(_InviteCreatorItem creator) {
    if (creator.avatarAsset != null && creator.avatarAsset!.isNotEmpty) {
      return Image.asset(
        creator.avatarAsset!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _avatarFallback(creator),
      );
    }
    if (creator.avatarUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: creator.avatarUrl,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => _avatarFallback(creator),
      );
    }
    return _avatarFallback(creator);
  }

  Widget _fallbackPlaceholder(_InviteCreatorItem creator) {
    return Container(
      color: const Color(0xFF252336),
      alignment: Alignment.center,
      child: Text(
        creator.name.isNotEmpty ? creator.name[0].toUpperCase() : '?',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 32,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _avatarFallback(_InviteCreatorItem creator) {
    return Container(
      color: const Color(0xFF333333),
      alignment: Alignment.center,
      child: Text(
        creator.name.isNotEmpty ? creator.name[0].toUpperCase() : '?',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
