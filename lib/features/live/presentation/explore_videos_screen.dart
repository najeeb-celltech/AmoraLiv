import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/location/device_location.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../social/presentation/profile_view_screen.dart';
import '../../wallet/presentation/wallet_providers.dart';
import '../../wallet/presentation/wallet_screen.dart';
import '../data/live_repository.dart';
import 'live_discover_screen.dart';
import 'live_mini_player_service.dart';
import 'live_providers.dart';
import 'live_swipe_screen.dart';

/// Item representing a video / live stream in Explore Category view
class ExploreVideoItem {
  final LiveRoom room;
  final int viewerCount;
  final String hostName;
  final int diamondCount;
  final String assetFallback;
  final String? avatarAsset;
  final String country;

  ExploreVideoItem({
    required this.room,
    required this.viewerCount,
    required this.hostName,
    required this.diamondCount,
    required this.assetFallback,
    this.avatarAsset,
    this.country = 'All Countries',
  });
}

/// Full screen displaying either "Nearby" or "New" videos using the exact
/// same 2-column video container design from For You and Explore.
class ExploreVideosScreen extends ConsumerStatefulWidget {
  /// 'nearby' or 'new'
  final String category;
  final Set<String>? initialCountries;
  final String initialCountry;

  const ExploreVideosScreen({
    super.key,
    required this.category,
    this.initialCountries,
    this.initialCountry = 'All Countries',
  });

  @override
  ConsumerState<ExploreVideosScreen> createState() =>
      _ExploreVideosScreenState();
}

class _ExploreVideosScreenState extends ConsumerState<ExploreVideosScreen> {
  final _scroll = ScrollController();
  bool _loading = false;
  int _coinBalance = 0;
  Set<String> _selectedCountries = {'All Countries'};
  Position? _pos;
  List<LiveRoom> _backendRooms = [];

  bool get _isNearby => widget.category == 'nearby';

  String get _countryLabel {
    if (_selectedCountries.isEmpty || _selectedCountries.contains('All Countries')) {
      return 'Countries';
    }
    if (_selectedCountries.length == 1) {
      return _selectedCountries.first;
    }
    return 'Countries';
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialCountries != null && widget.initialCountries!.isNotEmpty) {
      _selectedCountries = Set.from(widget.initialCountries!);
    } else if (widget.initialCountry != 'All Countries') {
      _selectedCountries = {widget.initialCountry};
    } else {
      _selectedCountries = {'All Countries'};
    }
    _hydrateCoinBalance();
    _refresh();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _hydrateCoinBalance() {
    unawaited(() async {
      try {
        final wallet = await ref.read(walletRepositoryProvider).loadWallet();
        if (!mounted) return;
        setState(() => _coinBalance = wallet.coinBalance);
      } catch (_) {}
    }());
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      if (_isNearby && _pos == null) {
        _pos = await DeviceLocation.tryReadForeground();
      }
      final page = await ref.read(liveRepositoryProvider).listRooms(
            scope: _isNearby ? 'nearby' : 'explore',
            lat: _pos?.latitude,
            lng: _pos?.longitude,
            limit: 16,
          );
      if (!mounted) return;
      setState(() {
        _backendRooms = page.rooms;
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openRoom(LiveRoom room) async {
    LiveMiniPlayerService.instance.close();
    final dummyRooms = [
      room,
      LiveRoom(id: 'dummy1', hostId: 'h1', hostName: 'Emma', hostAvatarFileId: '', title: 'Emma Live', mode: 'solo', status: 'live', zegoRoomId: '', viewerCount: 1205, coHostIds: const [], startedAt: DateTime.now().toIso8601String(), avatarAsset: 'assets/images/live/avatar_diana.jpg', assetFallback: 'assets/images/live/explore_lake.jpg'),
      LiveRoom(id: 'dummy2', hostId: 'h2', hostName: 'Liam', hostAvatarFileId: '', title: 'Liam Live', mode: 'solo', status: 'live', zegoRoomId: '', viewerCount: 890, coHostIds: const [], startedAt: DateTime.now().toIso8601String(), avatarAsset: 'assets/images/live/avatar_paul.jpg', assetFallback: 'assets/images/live/live_onboard_bg.jpg'),
      LiveRoom(id: 'dummy3', hostId: 'h3', hostName: 'Olivia', hostAvatarFileId: '', title: 'Olivia Live', mode: 'solo', status: 'live', zegoRoomId: '', viewerCount: 3400, coHostIds: const [], startedAt: DateTime.now().toIso8601String(), avatarAsset: 'assets/images/live/live_host_03.jpg', assetFallback: 'assets/images/live/explore_lake.jpg'),
    ];
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LiveSwipeScreen(rooms: dummyRooms, initialIndex: 0),
      ),
    );
    if (mounted) _refresh();
  }

  void _openWallet() {
    openWalletScreen(context, ref);
  }

  void _showCountryPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
                                  fontFamily: 'Outfit',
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
                                  fontFamily: 'Outfit',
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
                                color: context.isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF1F2F6),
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
                                fontFamily: 'Outfit',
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
                              fontFamily: 'Outfit',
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

  /// Curated fallback video items for Nearby
  List<ExploreVideoItem> get _nearbyItems => [
        ExploreVideoItem(
          room: LiveRoom(
            id: 'paul_live_01',
            hostId: 'paul_01',
            hostName: 'Paul',
            hostAvatarFileId: '',
            title: 'Sunset reflections at the lake',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_paul',
            viewerCount: 350,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 350,
          hostName: 'Paul',
          diamondCount: 12000,
          assetFallback: 'assets/images/live/explore_lake.jpg',
          avatarAsset: 'assets/images/live/avatar_paul.jpg',
          country: 'All Countries',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'diana_live_02',
            hostId: 'diana_02',
            hostName: 'Diana',
            hostAvatarFileId: '',
            title: 'Railroad bridge through the valley',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_diana',
            viewerCount: 210,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 210,
          hostName: 'Diana',
          diamondCount: 8500,
          assetFallback: 'assets/images/live/explore_railway.jpg',
          avatarAsset: 'assets/images/live/avatar_diana.jpg',
          country: 'All Countries',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'marco_live_05',
            hostId: 'marco_05',
            hostName: 'Marco',
            hostAvatarFileId: '',
            title: 'Milano evening street acoustic \u{1F3B8}',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_marco',
            viewerCount: 410,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 410,
          hostName: 'Marco',
          diamondCount: 16800,
          assetFallback: 'assets/images/live/live_host_01.jpg',
          avatarAsset: 'assets/images/couples/couple_01.jpg',
          country: 'Italy',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'elena_live_06',
            hostId: 'elena_06',
            hostName: 'Elena',
            hostAvatarFileId: '',
            title: 'Art studio watercolor live \u{1F3A8}',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_elena',
            viewerCount: 520,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 520,
          hostName: 'Elena',
          diamondCount: 21300,
          assetFallback: 'assets/images/live/live_host_02.jpg',
          avatarAsset: 'assets/images/couples/couple_02.jpg',
          country: 'Italy',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'lucas_live_07',
            hostId: 'lucas_07',
            hostName: 'Lucas',
            hostAvatarFileId: '',
            title: 'Sunset terrace lounge beats \u{1F3A7}',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_lucas',
            viewerCount: 380,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 380,
          hostName: 'Lucas',
          diamondCount: 13900,
          assetFallback: 'assets/images/live/live_host_04.jpg',
          avatarAsset: 'assets/images/couples/couple_03.jpg',
          country: 'United States',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'chloe_live_08',
            hostId: 'chloe_08',
            hostName: 'Chloe',
            hostAvatarFileId: '',
            title: 'Late night coffee & cozy chat \u{2615}',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_chloe',
            viewerCount: 290,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 290,
          hostName: 'Chloe',
          diamondCount: 11200,
          assetFallback: 'assets/images/live/live_host_06.jpg',
          avatarAsset: 'assets/images/couples/couple_04.jpg',
          country: 'France',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'mateo_live_09',
            hostId: 'mateo_09',
            hostName: 'Mateo',
            hostAvatarFileId: '',
            title: 'Rooftop golden hour session \u{1F305}',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_mateo',
            viewerCount: 670,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 670,
          hostName: 'Mateo',
          diamondCount: 28400,
          assetFallback: 'assets/images/live/live_host_01.jpg',
          avatarAsset: 'assets/images/couples/couple_05.jpg',
          country: 'Mexico',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'valeria_live_10',
            hostId: 'valeria_10',
            hostName: 'Valeria',
            hostAvatarFileId: '',
            title: 'City night lights walk \u{2728}',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_valeria',
            viewerCount: 450,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 450,
          hostName: 'Valeria',
          diamondCount: 19500,
          assetFallback: 'assets/images/live/live_host_02.jpg',
          avatarAsset: 'assets/images/couples/couple_06.jpg',
          country: 'Italy',
        ),
      ];

  /// Curated fallback video items for New
  List<ExploreVideoItem> get _newItems => [
        ExploreVideoItem(
          room: LiveRoom(
            id: 'alex_live_03',
            hostId: 'alex_03',
            hostName: 'Alex',
            hostAvatarFileId: '',
            title: 'Mountain views & chill music',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_alex',
            viewerCount: 150,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 150,
          hostName: 'Alex',
          diamondCount: 9500,
          assetFallback: 'assets/images/live/live_host_03.jpg',
          avatarAsset: 'assets/images/live/avatar_paul.jpg',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'sarah_live_04',
            hostId: 'sarah_04',
            hostName: 'Sarah',
            hostAvatarFileId: '',
            title: 'Hiking trail morning stream',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_sarah',
            viewerCount: 250,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 250,
          hostName: 'Sarah',
          diamondCount: 14200,
          assetFallback: 'assets/images/live/live_host_05.jpg',
          avatarAsset: 'assets/images/live/avatar_diana.jpg',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'maya_live_11',
            hostId: 'maya_11',
            hostName: 'Maya',
            hostAvatarFileId: '',
            title: 'First day on AmoraLiv! Say hi \u{1F44B}',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_maya',
            viewerCount: 95,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 95,
          hostName: 'Maya',
          diamondCount: 4200,
          assetFallback: 'assets/images/live/live_host_06.jpg',
          avatarAsset: 'assets/images/couples/couple_07.jpg',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'liam_live_12',
            hostId: 'liam_12',
            hostName: 'Liam',
            hostAvatarFileId: '',
            title: 'New setup acoustic guitar \u{1F3B8}',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_liam',
            viewerCount: 180,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 180,
          hostName: 'Liam',
          diamondCount: 7800,
          assetFallback: 'assets/images/live/live_host_01.jpg',
          avatarAsset: 'assets/images/couples/couple_08.jpg',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'bella_live_13',
            hostId: 'bella_13',
            hostName: 'Bella',
            hostAvatarFileId: '',
            title: 'Welcome to my world! \u{2728}',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_bella',
            viewerCount: 130,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 130,
          hostName: 'Bella',
          diamondCount: 6100,
          assetFallback: 'assets/images/live/live_host_02.jpg',
          avatarAsset: 'assets/images/couples/couple_01.jpg',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'noah_live_14',
            hostId: 'noah_14',
            hostName: 'Noah',
            hostAvatarFileId: '',
            title: 'Sunday morning coffee & chat \u{2615}',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_noah',
            viewerCount: 220,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 220,
          hostName: 'Noah',
          diamondCount: 9100,
          assetFallback: 'assets/images/live/live_host_04.jpg',
          avatarAsset: 'assets/images/couples/couple_02.jpg',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'zara_live_15',
            hostId: 'zara_15',
            hostName: 'Zara',
            hostAvatarFileId: '',
            title: 'Cooking & chatting live \u{1F373}',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_zara',
            viewerCount: 160,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 160,
          hostName: 'Zara',
          diamondCount: 8300,
          assetFallback: 'assets/images/live/live_host_05.jpg',
          avatarAsset: 'assets/images/couples/couple_03.jpg',
        ),
        ExploreVideoItem(
          room: LiveRoom(
            id: 'leo_live_16',
            hostId: 'leo_16',
            hostName: 'Leo',
            hostAvatarFileId: '',
            title: 'Exploring the old town streets \u{1F3DB}',
            mode: 'solo',
            status: 'live',
            zegoRoomId: 'room_leo',
            viewerCount: 310,
            coHostIds: [],
            startedAt: DateTime.now().toIso8601String(),
          ),
          viewerCount: 310,
          hostName: 'Leo',
          diamondCount: 12500,
          assetFallback: 'assets/images/live/live_host_03.jpg',
          avatarAsset: 'assets/images/couples/couple_04.jpg',
        ),
      ];

  List<ExploreVideoItem> _resolveItems() {
    final baseList = _isNearby ? _nearbyItems : _newItems;

    // Filter by country if selected for nearby
    final isFiltered = _isNearby &&
        _selectedCountries.isNotEmpty &&
        !_selectedCountries.contains('All Countries');

    final filteredBase = isFiltered
        ? baseList
            .where((item) =>
                _selectedCountries.contains(item.country) ||
                item.country == 'All Countries')
            .toList()
        : baseList;

    if (_backendRooms.isEmpty) return filteredBase;

    final backendItems = _backendRooms.map((room) {
      return ExploreVideoItem(
        room: room,
        viewerCount: room.viewerCount > 0 ? room.viewerCount : 120,
        hostName: room.hostName,
        diamondCount: 4500 + (room.id.hashCode.abs() % 8000),
        assetFallback: 'assets/images/live/explore_lake.jpg',
      );
    }).toList();

    return [...backendItems, ...filteredBase];
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(walletRefreshTickProvider, (_, _) => _hydrateCoinBalance());

    final items = _resolveItems();
    String title = 'New';
    if (widget.category == 'nearby') {
      title = 'Nearby';
    } else if (widget.category == 'popular') {
      title = 'Popular';
    } else if (widget.category == 'artists') {
      title = 'Artists';
    } else if (widget.category == 'ai_creators') {
      title = 'AI Creators';
    }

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
              // Top Header Bar with Back Button, Title, and Coin Pill
              Padding(
                padding: EdgeInsets.fromLTRB(4, 6, 14, 6),
                child: SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      // Back Button (<)
                      TapBounce(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 20,
                            color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                          ),
                        ),
                      ),
                      SizedBox(width: 4),

                      // Category Title
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                          letterSpacing: -0.3,
                        ),
                      ),

                      Spacer(),

                      // Country Filter (if Nearby)
                      if (_isNearby) ...[
                        TapBounce(
                          onTap: _showCountryPicker,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CountryBadgesWidget(selectedCountries: _selectedCountries),
                              SizedBox(width: 6),
                              Text(
                                _countryLabel,
                                style: TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: context.isDark ? const Color(0xFFE5E5EA) : Color(0xFF2C2C2E),
                                ),
                              ),
                              SizedBox(width: 2),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 18,
                                color: Color(0xFF8E8E93),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 10),
                      ],

                      // Coin Balance Pill matching For You & Explore
                      TapBounce(
                        onTap: _openWallet,
                        child: Container(
                          height: 34,
                          padding: EdgeInsets.fromLTRB(5, 3, 4, 3),
                          decoration: BoxDecoration(
                            color: context.isDark ? const Color(0xFF2C2C2E) : Color(0xFFF1F2F6),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Gold Coin Icon
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFFFFC700),
                                ),
                                child: Center(
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Color(0xFFE6A800),
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8),

                              // Coin balance text
                              Text(
                                '$_coinBalance',
                                style: TextStyle(
                                  color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              SizedBox(width: 8),

                              // Pink plus button (navigates to Coins page)
                              TapBounce(
                                key: const Key('explore_videos_coin_plus_button'),
                                onTap: () => openWalletScreen(context, ref),
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.add_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_loading)
                LinearProgressIndicator(
                  minHeight: 2,
                  color: Color(0xFFFA22CC),
                  backgroundColor: Colors.transparent,
                ),

              // 2-Column Grid using the exact same design
              Expanded(
                child: RefreshIndicator(
                  color: Color(0xFFFA22CC),
                  onRefresh: _refresh,
                  child: GridView.builder(
                    controller: _scroll,
                    physics: AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: EdgeInsets.fromLTRB(2, 2, 2, 32),
                    gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 3,
                      mainAxisSpacing: 3,
                      childAspectRatio: 0.65,
                    ),
                    itemCount: items.length,
                    itemBuilder: (ctx, i) {
                      final item = items[i];
                      return ExploreLiveCard(
                        room: item.room,
                        viewerCount: item.viewerCount,
                        hostName: item.hostName,
                        diamondCount: item.diamondCount,
                        assetFallback: item.assetFallback,
                        avatarAsset: item.avatarAsset,
                        onTap: () => _openRoom(
                          LiveRoom(
                            id: item.room.id,
                            hostId: item.room.hostId,
                            hostName: item.hostName,
                            hostAvatarFileId: item.room.hostAvatarFileId,
                            avatarAsset: item.avatarAsset,
                            assetFallback: item.assetFallback,
                            title: item.room.title,
                            mode: item.room.mode,
                            status: item.room.status,
                            zegoRoomId: item.room.zegoRoomId,
                            viewerCount: item.viewerCount,
                            coHostIds: item.room.coHostIds,
                            startedAt: item.room.startedAt,
                          ),
                        ),
                        onOpenProfile: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProfileViewScreen(
                                authId: item.room.hostId,
                                displayName: item.hostName,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}



