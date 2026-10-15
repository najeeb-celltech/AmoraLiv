import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../live/data/live_repository.dart';
import '../../live/presentation/live_discover_screen.dart';
import '../../live/presentation/live_swipe_screen.dart';
import '../../live/presentation/live_mini_player_service.dart';
import 'profile_view_screen.dart';

/// Top header search button that navigates to the Creator Search screen.
class HeaderSearchButton extends StatelessWidget {
  final VoidCallback? onTap;
  const HeaderSearchButton({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return TapBounce(
      onTap: onTap ??
          () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const CreatorSearchScreen(),
              ),
            );
          },
      child: SizedBox(
        width: 42,
        height: 42,
        child: Icon(
          LucideIcons.search,
          color: vox.ink,
          size: 22,
        ),
      ),
    );
  }
}

/// Creator model for the Search screen grid matching reference design.
class CreatorSearchItem {
  final String id;
  final String name;
  final int diamondCount;
  final int viewerCount;
  final String imageAsset;
  final String? avatarAsset;
  final bool isLive;
  final String country;

  const CreatorSearchItem({
    required this.id,
    required this.name,
    required this.diamondCount,
    required this.viewerCount,
    required this.imageAsset,
    this.avatarAsset,
    this.isLive = true,
    this.country = 'All Countries',
  });
}

/// Full screen creator search matching the reference design in media_1790758868068.png:
/// - App bar: Back arrow + "Search" title
/// - Rounded search field: "Search creators..."
/// - Filter tabs: "Following" and "For You"
/// - 2-column creator grid with live viewer count badge, creator name, and diamond count
class CreatorSearchScreen extends ConsumerStatefulWidget {
  final int initialTabIndex; // 0 for Following, 1 for For You

  const CreatorSearchScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  ConsumerState<CreatorSearchScreen> createState() => _CreatorSearchScreenState();
}

class _CreatorSearchScreenState extends ConsumerState<CreatorSearchScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  late int _selectedTab; // 0 = Following, 1 = For You
  String _query = '';
  Set<String> _selectedCountries = {'All Countries'};

  String get _countryLabel {
    if (_selectedCountries.isEmpty || _selectedCountries.contains('All Countries')) {
      return 'Countries';
    }
    if (_selectedCountries.length == 1) {
      return _selectedCountries.first;
    }
    return 'Countries';
  }

  static const List<CreatorSearchItem> _seedFollowing = [
    CreatorSearchItem(
      id: 'c1',
      name: 'Emma Wilson',
      diamondCount: 1500,
      viewerCount: 350,
      imageAsset: 'assets/images/live/live_host_01.jpg',
      avatarAsset: 'assets/images/live/avatar_diana.jpg',
      country: 'United States',
    ),
    CreatorSearchItem(
      id: 'c2',
      name: 'John Smith',
      diamondCount: 2300,
      viewerCount: 580,
      imageAsset: 'assets/images/live/live_host_02.jpg',
      avatarAsset: 'assets/images/live/avatar_paul.jpg',
      country: 'United Kingdom',
    ),
    CreatorSearchItem(
      id: 'c3',
      name: 'Sarah Jenkins',
      diamondCount: 1850,
      viewerCount: 210,
      imageAsset: 'assets/images/live/live_host_03.jpg',
      country: 'Canada',
    ),
    CreatorSearchItem(
      id: 'c4',
      name: 'David Miller',
      diamondCount: 3200,
      viewerCount: 920,
      imageAsset: 'assets/images/live/live_host_04.jpg',
      country: 'Germany',
    ),
  ];

  static const List<CreatorSearchItem> _seedForYou = [
    CreatorSearchItem(
      id: 'c5',
      name: 'Olivia Brown',
      diamondCount: 2900,
      viewerCount: 1150,
      imageAsset: 'assets/images/live/live_host_05.jpg',
      country: 'Italy',
    ),
    CreatorSearchItem(
      id: 'c6',
      name: 'Lucas Gray',
      diamondCount: 1750,
      viewerCount: 640,
      imageAsset: 'assets/images/live/live_host_06.jpg',
      country: 'France',
    ),
    CreatorSearchItem(
      id: 'c1',
      name: 'Emma Wilson',
      diamondCount: 1500,
      viewerCount: 350,
      imageAsset: 'assets/images/live/live_host_01.jpg',
      country: 'United States',
    ),
    CreatorSearchItem(
      id: 'c2',
      name: 'John Smith',
      diamondCount: 2300,
      viewerCount: 580,
      imageAsset: 'assets/images/live/live_host_02.jpg',
      country: 'United Kingdom',
    ),
    CreatorSearchItem(
      id: 'c3',
      name: 'Sarah Jenkins',
      diamondCount: 1850,
      viewerCount: 210,
      imageAsset: 'assets/images/live/live_host_03.jpg',
      country: 'Canada',
    ),
    CreatorSearchItem(
      id: 'c4',
      name: 'David Miller',
      diamondCount: 3200,
      viewerCount: 920,
      imageAsset: 'assets/images/live/live_host_04.jpg',
      country: 'Germany',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTabIndex;
    _searchCtrl.addListener(() {
      final q = _searchCtrl.text.trim();
      if (q != _query) {
        setState(() => _query = q);
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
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

  List<CreatorSearchItem> _getItems() {
    final list = _selectedTab == 0 ? _seedFollowing : _seedForYou;
    final matchesQuery = _query.isEmpty
        ? list
        : list
            .where((c) => c.name.toLowerCase().contains(_query.toLowerCase()))
            .toList();

    // Following tab does not use country filtering
    if (_selectedTab == 0) return matchesQuery;

    final isFiltered = _selectedCountries.isNotEmpty &&
        !_selectedCountries.contains('All Countries');

    if (!isFiltered) return matchesQuery;

    return matchesQuery
        .where((c) =>
            _selectedCountries.contains(c.country) ||
            c.country == 'All Countries')
        .toList();
  }

  void _openCreator(CreatorSearchItem creator) {
    // Open live swipe screen for live experience with fallback image
    final dummyRoom = LiveRoom(
      id: creator.id,
      hostId: creator.id,
      hostName: creator.name,
      hostAvatarFileId: '',
      title: '${creator.name}\u2019s Live',
      mode: 'solo',
      status: 'live',
      zegoRoomId: '',
      viewerCount: creator.viewerCount,
      coHostIds: const [],
      startedAt: DateTime.now().toIso8601String(),
      avatarAsset: creator.avatarAsset ?? creator.imageAsset,
      assetFallback: creator.imageAsset,
      diamondCount: creator.diamondCount,
    );

    LiveMiniPlayerService.instance.close();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LiveSwipeScreen(
          rooms: [dummyRoom],
          initialIndex: 0,
        ),
      ),
    );
  }

  void _openProfile(CreatorSearchItem creator) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileViewScreen(
          authId: creator.id,
          displayName: creator.name,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final isDark = context.isDark;
    final items = _getItems();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        top: true,
        bottom: true,
        child: Column(
          children: [
            // 1. Header Bar: Back Button + Centered Title "Search"
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        icon: Icon(
                          Icons.arrow_back,
                          color: vox.ink,
                          size: 24,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    Text(
                      'Search',
                      style: TextStyle(
                        color: vox.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 2. Search Input Row matching manage admins page
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2C2C2E) : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isDark ? const Color(0xFF3A3A3C) : const Color(0xFFE5E7EB),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Icon(Icons.search, color: Color(0xFF9CA3AF), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        textAlignVertical: TextAlignVertical.center,
                        onChanged: (val) {
                          setState(() {
                            _query = val.trim();
                          });
                        },
                        style: TextStyle(
                          fontSize: 16,
                          fontFamily: 'Roboto',
                          color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Search creators...',
                          hintStyle: TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontFamily: 'Roboto',
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    if (_query.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchCtrl.clear();
                          setState(() {
                            _query = '';
                          });
                        },
                        child: const Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: Color(0xFF9E9E9E),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // 3. Category Tabs: Following | For You
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TapBounce(
                      onTap: () => setState(() => _selectedTab = 0),
                      child: Center(
                        child: Text(
                          'Following',
                          style: TextStyle(
                            color: _selectedTab == 0 ? vox.ink : vox.muted,
                            fontSize: 16,
                            fontWeight: _selectedTab == 0
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TapBounce(
                      onTap: () => setState(() => _selectedTab = 1),
                      child: Center(
                        child: Text(
                          'For You',
                          style: TextStyle(
                            color: _selectedTab == 1 ? vox.ink : vox.muted,
                            fontSize: 16,
                            fontWeight: _selectedTab == 1
                                ? FontWeight.w700
                                : FontWeight.w500,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Country Selector Row matching Explore page (only shown on For You, removed from Following)
            if (_selectedTab != 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TapBounce(
                    onTap: _showCountryPicker,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        CountryBadgesWidget(selectedCountries: _selectedCountries),
                        const SizedBox(width: 8),
                        Text(
                          _countryLabel,
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isDark ? const Color(0xFFE5E5EA) : const Color(0xFF2C2C2E),
                            letterSpacing: -0.1,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: Color(0xFF8E8E93),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // 4. Video Containers Grid matching For You page
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.searchX,
                            color: vox.muted,
                            size: 48,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _query.isEmpty
                                ? 'No creators found'
                                : 'No creators matching "$_query"',
                            style: TextStyle(
                              color: vox.muted,
                              fontSize: 15,
                              fontFamily: 'Roboto',
                            ),
                          ),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(2, 2, 2, 8),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 3,
                        mainAxisSpacing: 3,
                        childAspectRatio: 0.65,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final creator = items[index];
                        return _CreatorGridCard(
                          creator: creator,
                          onTap: () => _openCreator(creator),
                          onOpenProfile: () => _openProfile(creator),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Video container identical to _FeedGridCard in the For You page (feed_screen.dart)
class _CreatorGridCard extends StatelessWidget {
  final CreatorSearchItem creator;
  final VoidCallback onTap;
  final VoidCallback onOpenProfile;

  const _CreatorGridCard({
    required this.creator,
    required this.onTap,
    required this.onOpenProfile,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = creator.avatarAsset ?? creator.imageAsset;
    final initial = creator.name.trim().isEmpty
        ? '?'
        : creator.name.trim().characters.first.toUpperCase();

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Full-bleed background photo
            Image.asset(
              creator.imageAsset,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: const Color(0xFF2A2740),
                child: const Icon(
                  Icons.image_not_supported_outlined,
                  color: Colors.white38,
                ),
              ),
            ),

            // 2. Top-left viewer pill
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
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
                      shadows: [
                        Shadow(color: Colors.black26, blurRadius: 2),
                      ],
                    ),
                    const SizedBox(width: 3.5),
                    Text(
                      '${creator.viewerCount}',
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
                        child: Image.asset(
                          avatar,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: const Color(0xFF333333),
                            alignment: Alignment.center,
                            child: Text(
                              initial,
                              style: const TextStyle(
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
                  const SizedBox(width: 6),

                  // Name and Diamond points
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: onOpenProfile,
                          child: Text(
                            creator.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              shadows: [
                                Shadow(
                                  color: context.amoraliv.ink,
                                  blurRadius: 4,
                                ),
                              ],
                            ),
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
                              '${creator.diamondCount}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.92),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                                shadows: [
                                  Shadow(
                                    color: context.amoraliv.ink,
                                    blurRadius: 4,
                                  ),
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
