import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/di/injector.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../social/data/social_repository.dart';
import '../data/live_repository.dart';
import 'live_discover_screen.dart';

class _InviteCreatorItem {
  final String id;
  final String name;
  final String thumbnailUrl;
  final String avatarUrl;
  final String? assetFallback;
  final String? avatarAsset;
  final String country;
  final int viewers;
  final int diamonds;
  final bool isSample;

  const _InviteCreatorItem({
    required this.id,
    required this.name,
    required this.thumbnailUrl,
    required this.avatarUrl,
    this.assetFallback,
    this.avatarAsset,
    this.country = 'United States',
    required this.viewers,
    required this.diamonds,
    this.isSample = false,
  });

  _InviteCreatorItem copyWith({
    String? thumbnailUrl,
    String? avatarUrl,
  }) {
    return _InviteCreatorItem(
      id: id,
      name: name,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      assetFallback: assetFallback,
      avatarAsset: avatarAsset,
      country: country,
      viewers: viewers,
      diamonds: diamonds,
      isSample: isSample,
    );
  }
}

// Homepage (FeedScreen / MockSocialFeed) post thumbnails and creator avatars
const _sampleFollowingCreators = [
  _InviteCreatorItem(
    id: 'sample_emma',
    name: 'Emma Wilson',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/live_host_01.jpg',
    country: 'United States',
    viewers: 350,
    diamonds: 1500,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_john',
    name: 'John Smith',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/live_host_02.jpg',
    country: 'United Kingdom',
    viewers: 580,
    diamonds: 2300,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_sarah',
    name: 'Sarah Jenkins',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1469474968028-56623f02e42e?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/live_host_03.jpg',
    country: 'Canada',
    viewers: 210,
    diamonds: 980,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_michael',
    name: 'Michael Chang',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/live_host_04.jpg',
    country: 'Japan',
    viewers: 920,
    diamonds: 3450,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_chloe',
    name: 'Chloe Bennett',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/live_host_05.jpg',
    country: 'United States',
    viewers: 440,
    diamonds: 1820,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_david',
    name: 'David Miller',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1519741497674-611481863552?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/live_host_06.jpg',
    country: 'Germany',
    viewers: 670,
    diamonds: 2900,
    isSample: true,
  ),
];

const _sampleForYouCreators = [
  _InviteCreatorItem(
    id: 'sample_sophia',
    name: 'Sophia Martinez',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/creator_media_01.jpg',
    country: 'Mexico',
    viewers: 820,
    diamonds: 4120,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_lucas',
    name: 'Lucas Rossi',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/creator_media_02.jpg',
    country: 'Italy',
    viewers: 650,
    diamonds: 2890,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_aria',
    name: 'Aria Taylor',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1469474968028-56623f02e42e?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/creator_media_03.jpg',
    country: 'United States',
    viewers: 490,
    diamonds: 1940,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_liam',
    name: 'Liam Vance',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/creator_media_04.jpg',
    country: 'United Kingdom',
    viewers: 370,
    diamonds: 1610,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_clara',
    name: 'Clara Dubois',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/creator_media_05.jpg',
    country: 'France',
    viewers: 530,
    diamonds: 2200,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_kenji',
    name: 'Kenji Sato',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1519741497674-611481863552?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/creator_media_06.jpg',
    country: 'Japan',
    viewers: 710,
    diamonds: 3100,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_aarav',
    name: 'Aarav Patel',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/creator_media_07.jpg',
    country: 'India',
    viewers: 940,
    diamonds: 3890,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_mateo',
    name: 'Mateo Silva',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/creator_media_08.jpg',
    country: 'Brazil',
    viewers: 460,
    diamonds: 1750,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_greta',
    name: 'Greta Weber',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/creator_media_09.jpg',
    country: 'Germany',
    viewers: 620,
    diamonds: 2740,
    isSample: true,
  ),
  _InviteCreatorItem(
    id: 'sample_chloe_ca',
    name: 'Chloe Bennett',
    thumbnailUrl:
        'https://images.unsplash.com/photo-1469474968028-56623f02e42e?w=1080&auto=format&fit=crop&q=80',
    avatarUrl:
        'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&auto=format&fit=crop&q=80',
    assetFallback: 'assets/images/live/creator_exclusive_01.jpg',
    country: 'Canada',
    viewers: 440,
    diamonds: 1820,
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
  String _invitingId = '';
  final Set<String> _invitedIds = {};
  final Set<String> _selectedIds = {};
  String _selectedTab = 'Following';
  bool _isSearching = false;
  String _searchQuery = '';

  Set<String> _selectedCountries = {'Worldwide'};

  String get _countryLabel {
    if (_selectedCountries.isEmpty ||
        _selectedCountries.contains('Worldwide') ||
        _selectedCountries.contains('All Countries')) {
      return 'Worldwide';
    }
    if (_selectedCountries.length == 1) {
      return _selectedCountries.first;
    }
    return 'Countries (${_selectedCountries.length})';
  }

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

  List<_InviteCreatorItem> _applyFeedThumbnails(
    List<_InviteCreatorItem> items,
    List<FeedPost> posts,
    SocialRepository socialRepo,
  ) {
    if (posts.isEmpty) return items;
    return [
      for (int i = 0; i < items.length; i++)
        () {
          final item = items[i];
          if (!item.isSample) return item;
          final post = posts[i % posts.length];
          final thumb = post.imageFileId.isNotEmpty
              ? socialRepo.postImageUrl(post.imageFileId)
              : item.thumbnailUrl;
          final avatar = post.authorAvatarFileId.isNotEmpty
              ? socialRepo.avatarUrl(post.authorAvatarFileId)
              : item.avatarUrl;
          return item.copyWith(
            thumbnailUrl: thumb.isNotEmpty ? thumb : item.thumbnailUrl,
            avatarUrl: avatar.isNotEmpty ? avatar : item.avatarUrl,
          );
        }(),
    ];
  }

  Future<void> _loadCreators() async {
    List<FeedPost> followingPosts = const [];
    List<FeedPost> explorePosts = const [];
    SocialRepository? socialRepo;

    if (sl.isRegistered<SocialRepository>()) {
      socialRepo = sl<SocialRepository>();
      try {
        final followingSnap =
            socialRepo.peekFeed('following') ??
            await socialRepo.fetchHome(scope: 'following');
        followingPosts = followingSnap.posts;
      } catch (_) {}
      try {
        final exploreSnap =
            socialRepo.peekFeed('explore') ??
            await socialRepo.fetchHome(scope: 'explore');
        explorePosts = exploreSnap.posts;
      } catch (_) {}

      if (mounted && (followingPosts.isNotEmpty || explorePosts.isNotEmpty)) {
        setState(() {
          if (followingPosts.isNotEmpty) {
            _followingList = _applyFeedThumbnails(
              _sampleFollowingCreators,
              followingPosts,
              socialRepo!,
            );
          }
          if (explorePosts.isNotEmpty) {
            _forYouList = _applyFeedThumbnails(
              _sampleForYouCreators,
              explorePosts,
              socialRepo!,
            );
          }
        });
      }
    }

    try {
      final res = await widget.repo.listRooms(scope: 'explore');
      final filteredRooms = res.rooms
          .where(
            (r) =>
                r.hostId.isNotEmpty &&
                !widget.alreadyOnStage.contains(r.hostId),
          )
          .toList();

      final repoCreators = <_InviteCreatorItem>[];
      for (int i = 0; i < filteredRooms.length; i++) {
        final r = filteredRooms[i];
        final matchingPost = explorePosts.cast<FeedPost?>().firstWhere(
          (p) => p != null && p.authorId == r.hostId && p.imageFileId.isNotEmpty,
          orElse: () => explorePosts.isNotEmpty
              ? explorePosts[i % explorePosts.length]
              : null,
        );
        final fallbackThumb = (socialRepo != null &&
                matchingPost != null &&
                matchingPost.imageFileId.isNotEmpty)
            ? socialRepo.postImageUrl(matchingPost.imageFileId)
            : '';
        final avatarUrl = r.hostAvatarFileId.isNotEmpty
            ? widget.repo.avatarUrl(r.hostAvatarFileId)
            : (socialRepo != null &&
                    matchingPost != null &&
                    matchingPost.authorAvatarFileId.isNotEmpty)
                ? socialRepo.avatarUrl(matchingPost.authorAvatarFileId)
                : '';
        final thumbUrl = fallbackThumb.isNotEmpty ? fallbackThumb : avatarUrl;

        repoCreators.add(
          _InviteCreatorItem(
            id: r.hostId,
            name: r.hostName,
            thumbnailUrl: thumbUrl,
            avatarUrl: avatarUrl,
            assetFallback: 'assets/images/live/explore_lake.jpg',
            country: 'Worldwide',
            viewers: r.viewerCount,
            diamonds: r.diamondCount ?? 0,
          ),
        );
      }

      if (mounted && repoCreators.isNotEmpty) {
        final baseFollowing = (socialRepo != null && followingPosts.isNotEmpty)
            ? _applyFeedThumbnails(
                _sampleFollowingCreators,
                followingPosts,
                socialRepo,
              )
            : _sampleFollowingCreators;
        final baseForYou = (socialRepo != null && explorePosts.isNotEmpty)
            ? _applyFeedThumbnails(
                _sampleForYouCreators,
                explorePosts,
                socialRepo,
              )
            : _sampleForYouCreators;

        setState(() {
          _followingList = [
            ...repoCreators,
            ...baseFollowing.where(
              (s) => !repoCreators.any((r) => r.id == s.id),
            ),
          ];
          _forYouList = [
            ...repoCreators.reversed,
            ...baseForYou.where(
              (s) => !repoCreators.any((r) => r.id == s.id),
            ),
          ];
        });
      }
    } catch (_) {}
  }

  void _onQueryChanged(String raw) {
    _debounce?.cancel();
    final q = raw.trim();
    setState(() {
      _searchQuery = q;
    });
    if (q.isEmpty) {
      setState(() {
        _hits = const [];
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 250), () => _search(q));
  }

  Future<void> _search(String q) async {
    try {
      final hits = await widget.repo.searchUsers(q);
      if (!mounted || _searchQuery.toLowerCase() != q.toLowerCase()) return;
      setState(() {
        _hits = hits;
      });
    } catch (_) {}
  }

  void _toggleSelect(_InviteCreatorItem creator) {
    if (widget.alreadyOnStage.contains(creator.id)) return;

    if (_selectedIds.contains(creator.id)) {
      setState(() {
        _selectedIds.remove(creator.id);
      });
    } else {
      setState(() {
        _selectedIds.add(creator.id);
      });
      _inviteItem(creator);
    }
  }

  Future<void> _inviteItem(_InviteCreatorItem u) async {
    if (_invitingId.isNotEmpty) return;
    if (widget.alreadyOnStage.contains(u.id)) return;
    if (_invitedIds.contains(u.id)) return;

    setState(() {
      _invitingId = u.id;
      _invitedIds.add(u.id);
      _selectedIds.add(u.id);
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
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      setState(() {
        _invitedIds.remove(u.id);
        _selectedIds.remove(u.id);
      });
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

  void _showCountryPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF161522),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        const countries = [
          ('Worldwide', '🌐'),
          ('Italy', '🇮🇹'),
          ('Mexico', '🇲🇽'),
          ('United States', '🇺🇸'),
          ('Canada', '🇨🇦'),
          ('United Kingdom', '🇬🇧'),
          ('India', '🇮🇳'),
          ('Brazil', '🇧🇷'),
          ('Japan', '🇯🇵'),
          ('Germany', '🇩🇪'),
          ('France', '🇫🇷'),
        ];
        final tempSelected = Set<String>.from(_selectedCountries);

        return StatefulBuilder(
          builder: (sheetCtx, setModalState) {
            return SafeArea(
              top: false,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.75,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Select Country',
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              if (!tempSelected.contains('Worldwide') &&
                                  !tempSelected.contains('All Countries') &&
                                  tempSelected.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                CountryBadgesWidget(
                                  selectedCountries: tempSelected,
                                ),
                              ],
                            ],
                          ),
                          if (!tempSelected.contains('Worldwide') &&
                              !tempSelected.contains('All Countries') &&
                              tempSelected.isNotEmpty)
                            TapBounce(
                              onTap: () {
                                setModalState(() {
                                  tempSelected.clear();
                                  tempSelected.add('Worldwide');
                                });
                              },
                              child: const Text(
                                'Reset',
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFFA22CC),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: countries.length,
                        itemBuilder: (ctx, i) {
                          final item = countries[i];
                          final isSelected =
                              tempSelected.contains(item.$1) ||
                              (item.$1 == 'Worldwide' &&
                                  (tempSelected.contains('All Countries') ||
                                      tempSelected.contains('Worldwide') ||
                                      tempSelected.isEmpty));
                          return ListTile(
                            leading: Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF2C2C2E),
                              ),
                              alignment: Alignment.center,
                              child: item.$1 == 'Worldwide'
                                  ? Icon(
                                      Icons.public_rounded,
                                      size: 20,
                                      color: isSelected
                                          ? const Color(0xFFFA22CC)
                                          : Colors.white70,
                                    )
                                  : Text(
                                      item.$2,
                                      style: const TextStyle(fontSize: 20),
                                    ),
                            ),
                            title: Text(
                              item.$1,
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                fontSize: 15,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? const Color(0xFFFA22CC)
                                    : Colors.white,
                              ),
                            ),
                            trailing: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? const Color(0xFFFA22CC)
                                    : Colors.transparent,
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFFFA22CC)
                                      : const Color(0xFF48484A),
                                  width: 1.5,
                                ),
                              ),
                              child: isSelected
                                  ? const Center(
                                      child: Icon(
                                        Icons.check_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    )
                                  : null,
                            ),
                            onTap: () {
                              setModalState(() {
                                if (item.$1 == 'Worldwide') {
                                  tempSelected.clear();
                                  tempSelected.add('Worldwide');
                                } else {
                                  tempSelected.remove('Worldwide');
                                  tempSelected.remove('All Countries');
                                  if (tempSelected.contains(item.$1)) {
                                    tempSelected.remove(item.$1);
                                    if (tempSelected.isEmpty) {
                                      tempSelected.add('Worldwide');
                                    }
                                  } else {
                                    tempSelected.add(item.$1);
                                  }
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                      child: TapBounce(
                        onTap: () {
                          setState(() {
                            _selectedCountries = Set.from(tempSelected);
                          });
                          Navigator.pop(ctx);
                        },
                        child: Container(
                          width: double.infinity,
                          height: 50,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(25),
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFFA22CC),
                                Color(0xFF936CE0),
                                Color(0xFF34ACEA),
                              ],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            tempSelected.contains('Worldwide') ||
                                    tempSelected.contains('All Countries') ||
                                    tempSelected.isEmpty
                                ? 'Apply Worldwide'
                                : 'Apply (${tempSelected.length})',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Roboto',
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final double sheetHeight = MediaQuery.sizeOf(context).height * 0.72;

    return Material(
      color: Colors.transparent,
      child: Container(
        height: sheetHeight,
        padding: const EdgeInsets.fromLTRB(3, 10, 3, 0),
        decoration: const BoxDecoration(
          color: Color(0xFF0F0E17),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              // 1. Drag handle
              Center(
                child: TapBounce(
                  onTap: widget.onClose,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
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
                            _searchQuery = '';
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

              // Country Selector free text with black & white earth icon (active on For You tab)
              if (_selectedTab == 'For You' && !_isSearching) ...[
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TapBounce(
                        onTap: _showCountryPicker,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 3,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Icon(
                                LucideIcons.globe,
                                size: 15,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _countryLabel,
                                style: const TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                  letterSpacing: -0.1,
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: Colors.white70,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Search field (if search is active)
              if (_isSearching) ...[
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1C2B),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                        width: 1,
                      ),
                    ),
                    child: TextField(
                      controller: _ctrl,
                      focusNode: _focus,
                      onChanged: _onQueryChanged,
                      cursorColor: const Color(0xFFFA22CC),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Roboto',
                      ),
                      decoration: InputDecoration(
                        filled: false,
                        isDense: true,
                        hintText: 'Search people to invite...',
                        hintStyle: TextStyle(
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: 14,
                          fontFamily: 'Roboto',
                        ),
                        prefixIcon: const Icon(
                          LucideIcons.search,
                          size: 18,
                          color: Colors.white70,
                        ),
                        suffixIcon: _ctrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(
                                  Icons.clear_rounded,
                                  size: 18,
                                  color: Colors.white70,
                                ),
                                onPressed: () {
                                  _ctrl.clear();
                                  _onQueryChanged('');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 6),

              // Creator Grid (Consistent Homepage Container Box Reference: childAspectRatio 0.65, tight spacing)
              Expanded(child: _buildGridContent()),
            ],
          ),
        ),
      ),
    );
  }

  List<_InviteCreatorItem> _getFilteredCreators() {
    final activeList = _selectedTab == 'Following'
        ? _followingList
        : _forYouList;

    if (_searchQuery.isEmpty) {
      if (_selectedTab == 'Following') {
        return activeList;
      }
      if (_selectedCountries.contains('Worldwide') ||
          _selectedCountries.contains('All Countries') ||
          _selectedCountries.isEmpty) {
        return activeList;
      }
      return activeList
          .where((c) => _selectedCountries.contains(c.country))
          .toList();
    }

    final q = _searchQuery.toLowerCase();
    final seenIds = <String>{};
    final results = <_InviteCreatorItem>[];

    // 1. Search creators in active tab
    for (final c in activeList) {
      if (c.name.toLowerCase().contains(q)) {
        if (seenIds.add(c.id)) {
          results.add(c);
        }
      }
    }

    // 2. Also search other tab to ensure any creator the user searches for is found
    final otherList = _selectedTab == 'Following'
        ? _forYouList
        : _followingList;
    for (final c in otherList) {
      if (c.name.toLowerCase().contains(q)) {
        if (seenIds.add(c.id)) {
          results.add(c);
        }
      }
    }

    // 3. Include any backend search hits
    for (int i = 0; i < _hits.length; i++) {
      final u = _hits[i];
      if (seenIds.add(u.authId)) {
        final samplePool = _forYouList;
        final fallbackItem = samplePool.isNotEmpty
            ? samplePool[i % samplePool.length]
            : null;
        final hitAvatar = widget.repo.avatarUrl(u.avatarFileId);
        results.add(
          _InviteCreatorItem(
            id: u.authId,
            name: u.displayName,
            thumbnailUrl: hitAvatar.isNotEmpty
                ? hitAvatar
                : (fallbackItem?.thumbnailUrl ?? ''),
            avatarUrl: hitAvatar,
            assetFallback: fallbackItem?.assetFallback ??
                ((i % 2 == 0)
                    ? 'assets/images/live/explore_lake.jpg'
                    : 'assets/images/live/explore_railway.jpg'),
            country: 'Worldwide',
            viewers: 120 + (i * 85),
            diamonds: 500 + (i * 240),
          ),
        );
      }
    }

    return results;
  }

  Widget _buildGridContent() {
    final list = _getFilteredCreators();

    if (_searchQuery.isNotEmpty && list.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.searchX, color: Colors.white38, size: 44),
            const SizedBox(height: 10),
            Text(
              'No creators matching "$_searchQuery"',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
      );
    }

    if (_searchQuery.isEmpty && _selectedTab == 'For You' && list.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.public_off_rounded,
              color: Colors.white38,
              size: 44,
            ),
            const SizedBox(height: 10),
            Text(
              'No creators found for $_countryLabel',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 12),
            TapBounce(
              onTap: () {
                setState(() {
                  _selectedCountries = {'Worldwide'};
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFA22CC),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Show Worldwide',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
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
    final bool isSelected =
        _selectedIds.contains(creator.id) || isInvited || onStage;

    return TapBounce(
      onTap: onStage ? null : () => _toggleSelect(creator),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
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
                        Colors.black.withValues(alpha: 0.68),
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
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.remove_red_eye_outlined,
                      size: 11.5,
                      color: Colors.white,
                      shadows: [Shadow(color: Colors.black26, blurRadius: 2)],
                    ),
                    const SizedBox(width: 3.5),
                    Text(
                      '${creator.viewers}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0,
                        shadows: [Shadow(color: Colors.black26, blurRadius: 2)],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 4. Top-right selection circle:
            // Filled with app's default color (0xFFFA22CC) with a tick mark when selected!
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? const Color(0xFFFA22CC)
                      : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? const Color(0xFFFA22CC) : Colors.white,
                    width: 2.0,
                  ),
                ),
                child: isInviting
                    ? const Padding(
                        padding: EdgeInsets.all(5),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : isSelected
                    ? const Center(
                        child: Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                      )
                    : null,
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
                    decoration: const BoxDecoration(shape: BoxShape.circle),
                    child: ClipOval(child: _buildAvatarImage(creator)),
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
                            const Text('💎', style: TextStyle(fontSize: 9.5)),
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
    if (creator.thumbnailUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: creator.thumbnailUrl,
        fit: BoxFit.cover,
        placeholder: (_, _) => Shimmer.fromColors(
          baseColor: const Color(0xFF2A2740),
          highlightColor: const Color(0xFF3A3654),
          child: Container(color: const Color(0xFF2A2740)),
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
    if (creator.avatarUrl.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: creator.avatarUrl,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => _avatarFallback(creator),
      );
    }
    if (creator.avatarAsset != null && creator.avatarAsset!.isNotEmpty) {
      return Image.asset(
        creator.avatarAsset!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _avatarFallback(creator),
      );
    }
    return _avatarFallback(creator);
  }

  Widget _fallbackPlaceholder(_InviteCreatorItem creator) {
    return Container(
      color: const Color(0xFF2A2740),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_not_supported_outlined,
        color: Colors.white38,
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
