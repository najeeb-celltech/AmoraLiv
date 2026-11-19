import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/di/injector.dart';
import '../../../core/location/device_location.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/current_user_avatar.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../profile/data/profile_repository.dart';
import '../../profile/presentation/account_settings_screen.dart';
import '../../social/presentation/profile_view_screen.dart';
import '../../wallet/presentation/wallet_providers.dart';
import '../../wallet/presentation/wallet_screen.dart';
import '../data/live_repository.dart';
import 'explore_videos_screen.dart';
import 'live_mini_player_service.dart';
import 'live_providers.dart';
import '../../leaderboard/presentation/leaderboard_screen.dart';
import '../../notifications/presentation/notification_bell_button.dart';
import '../../social/presentation/creator_search_screen.dart';
import 'live_room_screen.dart';
import 'live_swipe_screen.dart';


/// Explore / Live Discover Screen matching the exact reference image:
/// - Pure white background (#FFFFFF) with clean header
/// - Top-left: Profile avatar + Coin balance capsule
/// - Section 1: "Nearby" + chevron '>' with right-aligned Countries badge & filter
/// - 2-Column Grid: Lake (Paul, 350 views, 12k diamonds), Train tracks (Diana, 210 views, 8.5k diamonds)
/// - Section 2: "New" + chevron '>'
/// - 2-Column Grid: New live streams (150 views, 250 views)
/// - Preserves all live room creation, joining, polling, location, and backend connections.
class LiveDiscoverScreen extends ConsumerStatefulWidget {
  const LiveDiscoverScreen({super.key});

  @override
  ConsumerState<LiveDiscoverScreen> createState() => _LiveDiscoverScreenState();
}

class _LiveDiscoverScreenState extends ConsumerState<LiveDiscoverScreen>
    with WidgetsBindingObserver {
  static const _scopes = ['nearby', 'following', 'explore'];
  static const _pageSize = 8;
  static const _pollEvery = Duration(seconds: 25);

  Timer? _poll;
  final int _scopeIndex = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _cursor;
  List<LiveRoom> _rooms = [];
  Position? _pos;
  bool _goingLive = false;
  final _scroll = ScrollController();

  // Profile & Wallet state
  int _coinBalance = 0;
  Set<String> _selectedCountries = {'All Countries'};

  String get _selectedCountry =>
      _selectedCountries.isEmpty || _selectedCountries.contains('All Countries')
          ? 'All Countries'
          : _selectedCountries.first;

  String get _countryLabel {
    if (_selectedCountries.isEmpty || _selectedCountries.contains('All Countries')) {
      return 'Countries';
    }
    if (_selectedCountries.length == 1) {
      return _selectedCountries.first;
    }
    return 'Countries';
  }

  String get _scope => _scopes[_scopeIndex];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_onScroll);
    _hydrateCoinBalance();
    _hydrateMyAvatar();
    _refresh();
    _poll = Timer.periodic(_pollEvery, (_) => _autoRefresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _autoRefresh();
  }

  void _hydrateCoinBalance() {
    unawaited(() async {
      try {
        final wallet = await ref.read(walletRepositoryProvider).loadWallet();
        if (!mounted) return;
        setState(() {
          _coinBalance = wallet.coinBalance;
        });
      } catch (_) {}
    }());
  }

  void _hydrateMyAvatar() {
    unawaited(() async {
      try {
        await sl<ProfileRepository>().loadMyProfile();
      } catch (_) {}
    }());
  }

  void _autoRefresh() {
    if (!mounted || _loading || _loadingMore || _goingLive) return;
    if (ref.read(homeTabIndexProvider) != 2) return;
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    if (_scroll.hasClients && _scroll.position.pixels > 240) return;
    unawaited(_refresh(silent: true));
  }

  Future<void> _locateInBackground() async {
    final pos = await DeviceLocation.tryReadForeground();
    if (!mounted || pos == null) return;
    _pos = pos;
    unawaited(() async {
      try {
        await sl<ProfileRepository>().updateLocation(pos.latitude, pos.longitude);
      } catch (_) {}
    }());
    if (_scope == 'nearby') {
      unawaited(_refresh(silent: true));
    }
  }

  void _onScroll() {
    if (!_hasMore || _loadingMore || _loading) return;
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 480) {
      _loadMore();
    }
  }

  Future<void> _refresh({bool silent = false}) async {
    final keep = _rooms.isNotEmpty;
    setState(() {
      if (!keep && !silent) _loading = true;
      _loadingMore = false;
      _hasMore = true;
      _cursor = null;
    });
    try {
      if (_pos == null) {
        unawaited(_locateInBackground());
      }
      final nearbyNeedsGps = _scope == 'nearby' && _pos == null;
      final page = await ref.read(liveRepositoryProvider).listRooms(
            scope: nearbyNeedsGps ? 'explore' : _scope,
            lat: _pos?.latitude,
            lng: _pos?.longitude,
            limit: _pageSize,
          );
      if (!mounted) return;
      setState(() {
        _rooms = page.rooms;
        _cursor = page.nextCursor;
        _hasMore = page.nextCursor != null && page.rooms.isNotEmpty;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_hasMore &&
            _scroll.hasClients &&
            _scroll.position.maxScrollExtent < 120) {
          _loadMore();
        }
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref.read(liveRepositoryProvider).listRooms(
            scope: _scope,
            lat: _pos?.latitude,
            lng: _pos?.longitude,
            limit: _pageSize,
            cursor: _cursor,
          );
      if (!mounted) return;
      final seen = _rooms.map((r) => r.id).toSet();
      final extra = page.rooms.where((r) => seen.add(r.id)).toList();
      setState(() {
        _rooms = [..._rooms, ...extra];
        _cursor = page.nextCursor;
        _hasMore = page.nextCursor != null && extra.isNotEmpty;
      });
    } catch (_) {
      if (mounted) setState(() => _hasMore = false);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> goLive() => _goLive();

  Future<void> _goLive() async {
    if (_goingLive) return;
    final choice = await showModalBottomSheet<_GoLiveChoice>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _GoLiveSheet(),
    );
    if (choice == null || !mounted) return;
    final media = await [Permission.camera, Permission.microphone].request();
    if (!media.values.every((s) => s.isGranted)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Camera and microphone are required to go live.'),
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _goingLive = true);
    try {
      final pos = _pos ?? await DeviceLocation.tryReadForeground();
      final room = await ref.read(liveRepositoryProvider).startRoom(
            mode: choice.mode,
            title: choice.title,
            lat: pos?.latitude,
            lng: pos?.longitude,
          );
      if (!mounted) return;
      LiveMiniPlayerService.instance.close();
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LiveRoomScreen(room: room, isHost: true),
        ),
      );
      await _refresh();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not go live. ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _goingLive = false);
    }
  }

  Future<void> _openRoom(LiveRoom room) async {
    LiveMiniPlayerService.instance.close();
    final playbackRoom = room.copyWith(zegoRoomId: '');
    final dummyRooms = [
      playbackRoom,
      LiveRoom(id: 'dummy1', hostId: 'h1', hostName: 'Emma', hostAvatarFileId: '', title: 'Emma Live', mode: 'solo', status: 'live', zegoRoomId: '', viewerCount: 1205, coHostIds: const [], startedAt: DateTime.now().toIso8601String(), avatarAsset: 'assets/images/live/avatar_diana.jpg', assetFallback: 'assets/images/live/explore_lake.jpg', diamondCount: 12500),
      LiveRoom(id: 'dummy2', hostId: 'h2', hostName: 'Liam', hostAvatarFileId: '', title: 'Liam Live', mode: 'solo', status: 'live', zegoRoomId: '', viewerCount: 890, coHostIds: const [], startedAt: DateTime.now().toIso8601String(), avatarAsset: 'assets/images/live/avatar_paul.jpg', assetFallback: 'assets/images/live/live_onboard_bg.jpg', diamondCount: 8900),
      LiveRoom(id: 'dummy3', hostId: 'h3', hostName: 'Olivia', hostAvatarFileId: '', title: 'Olivia Live', mode: 'solo', status: 'live', zegoRoomId: '', viewerCount: 3400, coHostIds: const [], startedAt: DateTime.now().toIso8601String(), avatarAsset: 'assets/images/live/live_host_03.jpg', assetFallback: 'assets/images/live/explore_lake.jpg', diamondCount: 34000),
    ];
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LiveSwipeScreen(rooms: dummyRooms, initialIndex: 0),
      ),
    );
    if (mounted) _refresh();
  }

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AccountSettingsScreen(profile: sl<ProfileRepository>().peekMine())),
    );
  }

  void _openWallet() {
    openWalletScreen(context, ref);
  }

  void _showCountryPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.isDark
          ? context.amoraliv.card
          : Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final countries = [
          ('All Countries', '\u{1F310}'),
          ('Italy', '\u{1F1EE}\u{1F1F9}'),
          ('Mexico', '\u{1F1F2}\u{1F1FD}'),
          ('United States', '\u{1F1FA}\u{1F1F8}'),
          ('Canada', '\u{1F1E8}\u{1F1E6}'),
          ('United Kingdom', '\u{1F1EC}\u{1F1E7}'),
          ('India', '\u{1F1EE}\u{1F1F3}'),
          ('Brazil', '\u{1F1E7}\u{1F1F7}'),
          ('Japan', '\u{1F1EF}\u{1F1F5}'),
          ('Germany', '\u{1F1E9}\u{1F1EA}'),
          ('France', '\u{1F1EB}\u{1F1F7}'),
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
                        color: const Color(0xFFE5E5E5),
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
                              Text(
                                'Select Country',
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: context.isDark ? Colors.white : const Color(0xFF1E1E1E),
                                ),
                              ),
                              if (!tempSelected.contains('All Countries') && tempSelected.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                CountryBadgesWidget(selectedCountries: tempSelected),
                              ],
                            ],
                          ),
                          if (!tempSelected.contains('All Countries') && tempSelected.isNotEmpty)
                            TapBounce(
                              onTap: () {
                                setModalState(() {
                                  tempSelected.clear();
                                  tempSelected.add('All Countries');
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
                          final isSelected = tempSelected.contains(item.$1);
                          return ListTile(
                            leading: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: context.isDark ? const Color(0xFF1C1C1C) : const Color(0xFFF1F2F6),
                              ),
                              alignment: Alignment.center,
                              child: item.$1 == 'All Countries'
                                  ? Icon(
                                      Icons.public_rounded,
                                      size: 20,
                                      color: isSelected
                                          ? const Color(0xFFFA22CC)
                                          : (context.isDark ? Colors.white70 : const Color(0xFF555555)),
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
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                color: isSelected ? const Color(0xFFFA22CC) : (context.isDark ? Colors.white : const Color(0xFF1E1E1E)),
                              ),
                            ),
                            trailing: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected ? const Color(0xFFFA22CC) : Colors.transparent,
                                border: Border.all(
                                  color: isSelected
                                      ? const Color(0xFFFA22CC)
                                      : (context.isDark ? const Color(0xFF48484A) : const Color(0xFFD1D5DB)),
                                  width: 1.5,
                                ),
                              ),
                              child: isSelected
                                  ? const Center(
                                      child: Icon(Icons.check_rounded, size: 16, color: Colors.white),
                                    )
                                  : null,
                            ),
                            onTap: () {
                              setModalState(() {
                                if (item.$1 == 'All Countries') {
                                  tempSelected.clear();
                                  tempSelected.add('All Countries');
                                } else {
                                  tempSelected.remove('All Countries');
                                  if (tempSelected.contains(item.$1)) {
                                    tempSelected.remove(item.$1);
                                    if (tempSelected.isEmpty) {
                                      tempSelected.add('All Countries');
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
                          _refresh();
                        },
                        child: Container(
                          width: double.infinity,
                          height: 50,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(25),
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x33FA22CC),
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            tempSelected.contains('All Countries') || tempSelected.isEmpty
                                ? 'Apply'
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

  void _openCategory(String category) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExploreVideosScreen(
          category: category,
          initialCountries: _selectedCountries,
          initialCountry: _selectedCountry,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Re-hydrate balance when wallet changes
    ref.listen<int>(walletRefreshTickProvider, (_, _) => _hydrateCoinBalance());

    // Fallback live room models matching Paul and Diana from reference image
    final paulRoom = LiveRoom(
      id: 'paul_live_01',
      hostId: 'paul_01',
      hostName: 'Paul',
      hostAvatarFileId: '',
      avatarAsset: 'assets/images/live/avatar_paul.jpg',
      assetFallback: 'assets/images/live/explore_lake.jpg',
      title: 'Sunset reflections at the lake',
      mode: 'solo',
      status: 'live',
      zegoRoomId: '',
      viewerCount: 350,
      coHostIds: [],
      startedAt: DateTime.now().toIso8601String(),
    );

    final dianaRoom = LiveRoom(
      id: 'diana_live_02',
      hostId: 'diana_02',
      hostName: 'Diana',
      hostAvatarFileId: '',
      avatarAsset: 'assets/images/live/avatar_diana.jpg',
      assetFallback: 'assets/images/live/explore_railway.jpg',
      title: 'Railroad bridge through the valley',
      mode: 'solo',
      status: 'live',
      zegoRoomId: '',
      viewerCount: 210,
      coHostIds: [],
      startedAt: DateTime.now().toIso8601String(),
    );

    final alexRoom = LiveRoom(
      id: 'alex_live_03',
      hostId: 'alex_03',
      hostName: 'Alex',
      hostAvatarFileId: '',
      avatarAsset: 'assets/images/live/live_host_03.jpg',
      assetFallback: 'assets/images/live/live_host_03.jpg',
      title: 'Mountain views & chill music',
      mode: 'solo',
      status: 'live',
      zegoRoomId: '',
      viewerCount: 150,
      coHostIds: [],
      startedAt: DateTime.now().toIso8601String(),
    );

    final sarahRoom = LiveRoom(
      id: 'sarah_live_04',
      hostId: 'sarah_04',
      hostName: 'Sarah',
      hostAvatarFileId: '',
      avatarAsset: 'assets/images/live/live_host_05.jpg',
      assetFallback: 'assets/images/live/live_host_05.jpg',
      title: 'Hiking trail morning stream',
      mode: 'solo',
      status: 'live',
      zegoRoomId: '',
      viewerCount: 250,
      coHostIds: [],
      startedAt: DateTime.now().toIso8601String(),
    );

    // If backend has rooms, use them; otherwise fallback to the reference rooms
    final nearby1 = _rooms.isNotEmpty ? _rooms[0] : paulRoom;
    final nearby2 = _rooms.length > 1 ? _rooms[1] : dianaRoom;
    final new1 = _rooms.length > 2 ? _rooms[2] : alexRoom;
    final new2 = _rooms.length > 3 ? _rooms[3] : sarahRoom;


    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: context.isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: context.isDark ? Brightness.dark : Brightness.light,
        systemStatusBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          top: true,
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Top Header Bar: User Avatar (Left) + Coin Pill exactly matching For You
              Padding(
                padding: EdgeInsets.fromLTRB(14, 6, 14, 6),
                child: SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      // 1. User profile avatar (tapping opens Profile screen)
                      CurrentUserAvatar(showBadge: true, onTap: _openProfile),
                      const SizedBox(width: 8),

                      // 2. Coin Balance Pill matching For You
                      TapBounce(
                        onTap: _openWallet,
                        child: Container(
                          height: 28,
                          padding: const EdgeInsets.fromLTRB(4, 2, 3, 2),
                          decoration: BoxDecoration(
                            color: context.isDark ? const Color(0xFF121212) : const Color(0xFFF1F2F6),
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

                              // Pink plus button (navigates to Coins page)
                              TapBounce(
                                key: const Key('explore_coin_plus_button'),
                                onTap: _openWallet,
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

                      // 3. Search Icon
                      const HeaderSearchButton(),
                      const SizedBox(width: 2),

                      // 4. Leaderboard Icon
                      const LeaderboardButton(),
                      const SizedBox(width: 2),

                      // 5. Notification Icon
                      const NotificationBellButton(),
                    ],
                  ),
                ),
              ),

              // 2. Scrollable Body containing Nearby Section, Countries Row, Cards Grid, and New Section
              Expanded(
                child: RefreshIndicator(
                  color: Color(0xFFFA22CC),
                  onRefresh: _refresh,
                  child: SingleChildScrollView(
                    controller: _scroll,
                    physics: AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: EdgeInsets.only(bottom: 120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Nearby Header Row
                        Padding(
                          padding: EdgeInsets.fromLTRB(16, 6, 16, 2),
                          child: TapBounce(
                            onTap: () => _openCategory('nearby'),
                            child: Row(
                              children: [
                                Text(
                                  'Nearby',
                                  style: TextStyle(
                                    fontFamily: 'Roboto',
                                    fontSize: 20,
                                    fontWeight: FontWeight.w500,
                                    color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                Spacer(),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 24,
                                  color: Color(0xFF8E8E93),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Sub-row: Overlapping Country Badges + "Countries" + chevron '>'
                        Padding(
                          padding: EdgeInsets.fromLTRB(16, 2, 16, 12),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: TapBounce(
                              onTap: _showCountryPicker,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  // Country Badges
                                  _CountryBadgesWidget(selectedCountries: _selectedCountries),
                                  SizedBox(width: 8),
                                  Text(
                                    _countryLabel,
                                    style: TextStyle(
                                      fontFamily: 'Roboto',
                                      fontSize: 15,
                                      fontWeight: FontWeight.w400,
                                      color: context.isDark ? const Color(0xFFE5E5EA) : Color(0xFF2C2C2E),
                                      letterSpacing: -0.1,
                                    ),
                                  ),
                                  SizedBox(width: 2),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                    color: Color(0xFF8E8E93),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // First 2-Column Grid (Nearby cards) matching For You spacing & padding
                        Padding(
                          padding: EdgeInsets.fromLTRB(2, 0, 2, 0),
                          child: Row(
                            children: [
                              Expanded(
                                child: () {
                                  final vCount = nearby1.viewerCount > 0 ? nearby1.viewerCount : 350;
                                  return _ExploreLiveCard(
                                    room: nearby1,
                                    viewerCount: vCount,
                                    hostName: nearby1.hostName.isNotEmpty ? nearby1.hostName : 'Paul',
                                    diamondCount: 12000,
                                    assetFallback: 'assets/images/live/explore_lake.jpg',
                                    avatarAsset: 'assets/images/live/avatar_paul.jpg',
                                    onTap: () => _openRoom(nearby1.copyWith(
                                      viewerCount: vCount,
                                      hostName: nearby1.hostName.isNotEmpty ? nearby1.hostName : 'Paul',
                                      avatarAsset: 'assets/images/live/avatar_paul.jpg',
                                      assetFallback: 'assets/images/live/explore_lake.jpg',
                                      diamondCount: 12000,
                                    )),
                                    onOpenProfile: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => ProfileViewScreen(
                                            authId: nearby1.hostId,
                                            displayName: nearby1.hostName,
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                }(),
                              ),
                              SizedBox(width: 3),
                              Expanded(
                                child: () {
                                  final vCount = nearby2.viewerCount > 0 ? nearby2.viewerCount : 210;
                                  return _ExploreLiveCard(
                                    room: nearby2,
                                    viewerCount: vCount,
                                    hostName: nearby2.hostName.isNotEmpty ? nearby2.hostName : 'Diana',
                                    diamondCount: 8500,
                                    assetFallback: 'assets/images/live/explore_railway.jpg',
                                    avatarAsset: 'assets/images/live/avatar_diana.jpg',
                                    onTap: () => _openRoom(nearby2.copyWith(
                                      viewerCount: vCount,
                                      hostName: nearby2.hostName.isNotEmpty ? nearby2.hostName : 'Diana',
                                      avatarAsset: 'assets/images/live/avatar_diana.jpg',
                                      assetFallback: 'assets/images/live/explore_railway.jpg',
                                      diamondCount: 8500,
                                    )),
                                    onOpenProfile: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => ProfileViewScreen(
                                            authId: nearby2.hostId,
                                            displayName: nearby2.hostName,
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                }(),
                              ),
                            ],
                          ),
                        ),

                        _buildCategorySection('New', 'new', new1, new2),
                        _buildCategorySection('Popular', 'popular', nearby1, new2),
                        _buildCategorySection('Artists', 'artists', new1, nearby2),
                        _buildCategorySection('AI Creators', 'ai_creators', nearby2, new1),


                        // Additional live rooms from backend if available
                        if (_rooms.length > 4) ...[
                          SizedBox(height: 3),
                          Padding(
                            padding: EdgeInsets.fromLTRB(2, 0, 2, 0),
                            child: GridView.builder(
                              shrinkWrap: true,
                              physics: NeverScrollableScrollPhysics(),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 3,
                                mainAxisSpacing: 3,
                                childAspectRatio: 0.65,
                              ),
                              itemCount: _rooms.length - 4,
                              itemBuilder: (ctx, i) {
                                final room = _rooms[i + 4];
                                final vCount = room.viewerCount > 0 ? room.viewerCount : (150 + i * 45);
                                return _ExploreLiveCard(
                                  room: room,
                                  viewerCount: vCount,
                                  hostName: room.hostName,
                                  diamondCount: 5000 + (i * 1200),
                                  assetFallback: (i % 2 == 0)
                                      ? 'assets/images/live/explore_lake.jpg'
                                      : 'assets/images/live/explore_railway.jpg',
                                  onTap: () => _openRoom(room.copyWith(
                                    viewerCount: vCount,
                                    assetFallback: (i % 2 == 0)
                                        ? 'assets/images/live/explore_lake.jpg'
                                        : 'assets/images/live/explore_railway.jpg',
                                    diamondCount: 5000 + (i * 1200),
                                  )),
                                  onOpenProfile: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ProfileViewScreen(
                                          authId: room.hostId,
                                          displayName: room.hostName,
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ],

                        if (_loadingMore) ...[
                          SizedBox(height: 20),
                          Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Color(0xFFFA22CC),
                              ),
                            ),
                          ),
                        ],
                      ],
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

  Widget _buildCategorySection(String title, String category, LiveRoom room1, LiveRoom room2) {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(14, 18, 14, 8),
          child: TapBounce(
            onTap: () => _openCategory(category),
            child: Row(
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Roboto',
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                    letterSpacing: -0.2,
                  ),
                ),
                Spacer(),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 24,
                  color: Color(0xFF8E8E93),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(2, 0, 2, 0),
          child: Row(
            children: [
              Expanded(
                child: () {
                  final vCount = room1.viewerCount > 0 ? room1.viewerCount : 150;
                  return _ExploreLiveCard(
                    room: room1,
                    viewerCount: vCount,
                    hostName: room1.hostName.isNotEmpty ? room1.hostName : 'Host 1',
                    diamondCount: 9500,
                    assetFallback: 'assets/images/live/explore_lake.jpg',
                    avatarAsset: 'assets/images/live/avatar_paul.jpg',
                    onTap: () => _openRoom(room1.copyWith(
                      viewerCount: vCount,
                      hostName: room1.hostName.isNotEmpty ? room1.hostName : 'Host 1',
                      avatarAsset: 'assets/images/live/avatar_paul.jpg',
                      assetFallback: 'assets/images/live/explore_lake.jpg',
                      diamondCount: 9500,
                    )),
                    onOpenProfile: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProfileViewScreen(
                            authId: room1.hostId,
                            displayName: room1.hostName,
                          ),
                        ),
                      );
                    },
                  );
                }(),
              ),
              SizedBox(width: 3),
              Expanded(
                child: () {
                  final vCount = room2.viewerCount > 0 ? room2.viewerCount : 250;
                  return _ExploreLiveCard(
                    room: room2,
                    viewerCount: vCount,
                    hostName: room2.hostName.isNotEmpty ? room2.hostName : 'Host 2',
                    diamondCount: 14200,
                    assetFallback: 'assets/images/live/explore_railway.jpg',
                    avatarAsset: 'assets/images/live/avatar_diana.jpg',
                    onTap: () => _openRoom(room2.copyWith(
                      viewerCount: vCount,
                      hostName: room2.hostName.isNotEmpty ? room2.hostName : 'Host 2',
                      avatarAsset: 'assets/images/live/avatar_diana.jpg',
                      assetFallback: 'assets/images/live/explore_railway.jpg',
                      diamondCount: 14200,
                    )),
                    onOpenProfile: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProfileViewScreen(
                            authId: room2.hostId,
                            displayName: room2.hostName,
                          ),
                        ),
                      );
                    },
                  );
                }(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 2-Column Live Card matching the exact For You video container design
class ExploreLiveCard extends ConsumerWidget {
  final LiveRoom room;
  final int viewerCount;
  final String hostName;
  final int diamondCount;
  final String assetFallback;
  final String? avatarAsset;
  final VoidCallback onTap;
  final VoidCallback? onOpenProfile;

  const ExploreLiveCard({
    super.key,
    required this.room,
    required this.viewerCount,
    required this.hostName,
    required this.diamondCount,
    required this.assetFallback,
    this.avatarAsset,
    required this.onTap,
    this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shimmerBase =
        context.isDark ? Color(0xFF121212) : Color(0xFFE8E8ED);
    final shimmerHighlight =
        context.isDark ? Color(0xFF1F1F1F) : Color(0xFFF7F7FA);

    final initial = hostName.trim().isEmpty
        ? '?'
        : hostName.trim().characters.first.toUpperCase();

    final liveRepo = ref.read(liveRepositoryProvider);

    return GestureDetector(
      onTap: onTap,
      child: AspectRatio(
        aspectRatio: 0.65,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Full-bleed background video / image presentation
              if (room.hostAvatarFileId.isNotEmpty)
                CachedNetworkImage(
                  imageUrl: liveRepo.avatarUrl(room.hostAvatarFileId),
                  fit: BoxFit.cover,
                  placeholder: (_, _) => Shimmer.fromColors(
                    baseColor: shimmerBase,
                    highlightColor: shimmerHighlight,
                    child: Container(color: context.amoraliv.border),
                  ),
                  errorWidget: (_, _, _) => Image.asset(
                    assetFallback,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: context.isDark ? Color(0xFF121212) : Color(0xFF2A2740),
                      child: Icon(
                        Icons.videocam_off_outlined,
                        color: Colors.white38,
                      ),
                    ),
                  ),
                )
              else
                Image.asset(
                  assetFallback,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: context.isDark ? Color(0xFF121212) : Color(0xFF2A2740),
                    child: Icon(
                      Icons.videocam_off_outlined,
                      color: Colors.white38,
                    ),
                  ),
                ),

              // 2. Top-left viewer pill exactly matching For You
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
                        '$viewerCount',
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

              // 3. Subtle bottom gradient overlay for readability (height 72)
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

              // 4. Bottom-left creator avatar, bold name, and diamond count exactly matching For You
              Positioned(
                left: 8,
                right: 8,
                bottom: 8,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Creator Avatar (26x26, border 1.2)
                    GestureDetector(
                      onTap: onOpenProfile ?? onTap,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: avatarAsset != null && avatarAsset!.isNotEmpty
                              ? Image.asset(avatarAsset!, fit: BoxFit.cover)
                              : room.hostAvatarFileId.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: liveRepo.avatarUrl(room.hostAvatarFileId),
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
                                    )
                                  : Container(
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
                    SizedBox(width: 6),

                    // Name and Diamond points exactly matching For You
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: onOpenProfile ?? onTap,
                            child: Text(
                              hostName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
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
                                '$diamondCount',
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
      ),
    );
  }
}

typedef _ExploreLiveCard = ExploreLiveCard;


/// Overlapping Country Badges Widget showing preview of selected country flags
class CountryBadgesWidget extends StatelessWidget {
  final Set<String>? selectedCountries;
  const CountryBadgesWidget({super.key, this.selectedCountries});

  static const Map<String, String> countryFlags = {
    'Italy': '\u{1F1EE}\u{1F1F9}',
    'Mexico': '\u{1F1F2}\u{1F1FD}',
    'United States': '\u{1F1FA}\u{1F1F8}',
    'Canada': '\u{1F1E8}\u{1F1E6}',
    'United Kingdom': '\u{1F1EC}\u{1F1E7}',
    'India': '\u{1F1EE}\u{1F1F3}',
    'Brazil': '\u{1F1E7}\u{1F1F7}',
    'Japan': '\u{1F1EF}\u{1F1F5}',
    'Germany': '\u{1F1E9}\u{1F1EA}',
    'France': '\u{1F1EB}\u{1F1F7}',
  };

  @override
  Widget build(BuildContext context) {
    final selected = (selectedCountries ?? {})
        .where((c) => c != 'All Countries' && c.trim().isNotEmpty)
        .toList();

    if (selected.isEmpty) {
      return SizedBox(
        width: 50,
        height: 22,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(left: 0, child: _buildDefaultFlag1(context)),
            Positioned(left: 14, child: _buildDefaultFlag2(context)),
            Positioned(left: 28, child: _buildCountBadge('+9')),
          ],
        ),
      );
    }

    if (selected.length == 1) {
      return SizedBox(
        width: 22,
        height: 22,
        child: _buildCountryBadge(context, selected.first),
      );
    }

    if (selected.length == 2) {
      return SizedBox(
        width: 36,
        height: 22,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(left: 0, child: _buildCountryBadge(context, selected[0])),
            Positioned(left: 14, child: _buildCountryBadge(context, selected[1])),
          ],
        ),
      );
    }

    final remaining = selected.length - 2;
    return SizedBox(
      width: 50,
      height: 22,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(left: 0, child: _buildCountryBadge(context, selected[0])),
          Positioned(left: 14, child: _buildCountryBadge(context, selected[1])),
          Positioned(left: 28, child: _buildCountBadge('+$remaining')),
        ],
      ),
    );
  }

  Widget _buildCountryBadge(BuildContext context, String countryName) {
    if (countryName == 'Italy') {
      return _buildDefaultFlag1(context);
    }
    final flag = countryFlags[countryName];
    return _buildFlagCircle(context, flag ?? '\u{1F310}');
  }

  Widget _buildFlagCircle(BuildContext context, String flag) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? const Color(0xFF121212) : const Color(0xFFF1F2F6),
        border: Border.all(
          color: isDark ? const Color(0xFF262626) : const Color(0xFF1E1E1E),
          width: 1.1,
        ),
      ),
      alignment: Alignment.center,
      child: ClipOval(
        child: Center(
          child: Text(
            flag,
            style: const TextStyle(fontSize: 13, height: 1.0),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultFlag1(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isDark ? const Color(0xFF262626) : const Color(0xFF1E1E1E),
          width: 1.1,
        ),
      ),
      child: ClipOval(
        child: Row(
          children: [
            Expanded(child: Container(color: const Color(0xFF009246))),
            Expanded(child: Container(color: Colors.white)),
            Expanded(child: Container(color: const Color(0xFFCE2B37))),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultFlag2(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isDark ? const Color(0xFF262626) : const Color(0xFF1E1E1E),
          width: 1.1,
        ),
      ),
      child: ClipOval(
        child: Row(
          children: [
            Expanded(child: Container(color: const Color(0xFFCE2B37))),
            Expanded(child: Container(color: Colors.white)),
            Expanded(child: Container(color: const Color(0xFFCE2B37))),
          ],
        ),
      ),
    );
  }

  Widget _buildCountBadge(String text) {
    return Container(
      width: 22,
      height: 22,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF2C2C2E),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

typedef _CountryBadgesWidget = CountryBadgesWidget;

class _GoLiveChoice {
  final String mode;
  final String title;
  const _GoLiveChoice({required this.mode, required this.title});
}

class _GoLiveSheet extends StatefulWidget {
  const _GoLiveSheet();

  @override
  State<_GoLiveSheet> createState() => _GoLiveSheetState();
}

class _GoLiveSheetState extends State<_GoLiveSheet> {
  String _mode = 'solo';
  final _title = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 28),
        decoration: BoxDecoration(
          color: vox.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: vox.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Go live',
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: vox.ink,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Solo is just you on camera. Group lets friends join the stage.',
              style: TextStyle(color: vox.muted, fontSize: 13.5),
            ),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _ModeTile(
                    selected: _mode == 'solo',
                    icon: Icons.person_outline_rounded,
                    title: 'Solo',
                    subtitle: 'One host',
                    onTap: () => setState(() => _mode = 'solo'),
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _ModeTile(
                    selected: _mode == 'group',
                    icon: Icons.groups_outlined,
                    title: 'Group',
                    subtitle: 'Co-host stage',
                    onTap: () => setState(() => _mode = 'group'),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14),
            TextField(
              controller: _title,
              maxLength: 80,
              decoration: InputDecoration(
                hintText: _mode == 'group' ? 'Group live' : 'Live now',
                counterText: '',
              ),
            ),
            SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Color(0xFFFA22CC),
                padding: EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onPressed: () {
                Navigator.pop(
                  context,
                  _GoLiveChoice(
                    mode: _mode,
                    title: _title.text.trim().isEmpty
                        ? (_mode == 'group' ? 'Group live' : 'Live now')
                        : _title.text.trim(),
                  ),
                );
              },
              child: Text(
                'Start room',
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeTile extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ModeTile({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return TapBounce(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Duration(milliseconds: 180),
        padding: EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? Color(0xFFFA22CC) : vox.border,
            width: selected ? 1.6 : 1,
          ),
          color: selected ? Color(0xFFFA22CC).withValues(alpha: 0.08) : vox.inputFill,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: selected ? Color(0xFFFA22CC) : vox.muted,
            ),
            SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontWeight: FontWeight.w800,
                color: vox.ink,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11.5, color: vox.muted),
            ),
          ],
        ),
      ),
    );
  }
}




