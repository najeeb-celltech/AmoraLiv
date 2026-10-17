import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_icons.dart';
import '../../../core/widgets/tap_bounce.dart';
// import '../../social/presentation/profile_view_screen.dart';
import '../data/leaderboard_repository.dart';

/// Header icon button that opens the Leaderboard screen.
class LeaderboardButton extends StatelessWidget {
  const LeaderboardButton({super.key});

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return TapBounce(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
        );
      },
      child: SizedBox(
        width: 42,
        height: 42,
        child: Center(
          child: AmoraLeaderboardIcon(color: vox.ink, size: 24),
        ),
      ),
    );
  }
}

/// Leaderboard item model representing a ranked creator or family.
class _LeaderboardDisplayItem {
  final int rank;
  final String userId;
  final String displayName;
  final String? avatarAsset;
  final String? avatarFileId;
  final int coins;

  const _LeaderboardDisplayItem({
    required this.rank,
    required this.userId,
    required this.displayName,
    this.avatarAsset,
    this.avatarFileId,
    required this.coins,
  });
}

/// Leaderboard Screen matching the reference design in media_1790758944369.png:
/// - App bar: Back arrow + "Creators" and "Family" category tabs
/// - Timeframe pill capsule: "Daily", "Weekly", "All Time"
/// - List of ranks: 1, 2, 3, 4, 5... with circular avatar, name, diamond outline icon, and coin count
/// - Automatically adapts: pure white for light theme, dark for dark theme
/// - Uses consistent app containers, theme tokens, and typography
class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  int _selectedCategory = 0; // 0 = Creators, 1 = Family
  int _selectedTimeframe = 0; // 0 = Daily, 1 = Weekly, 2 = All Time
  bool _loading = false;
  LeaderboardSnapshot? _data;

  static const List<_LeaderboardDisplayItem> _seedCreators = [
    _LeaderboardDisplayItem(
      rank: 1,
      userId: 'creator_1',
      displayName: 'Creator 1',
      coins: 15000,
      avatarAsset: 'assets/images/couples/couple_01.jpg',
    ),
    _LeaderboardDisplayItem(
      rank: 2,
      userId: 'creator_2',
      displayName: 'Creator 2',
      coins: 12000,
      avatarAsset: 'assets/images/live/avatar_paul.jpg',
    ),
    _LeaderboardDisplayItem(
      rank: 3,
      userId: 'creator_3',
      displayName: 'Creator 3',
      coins: 10000,
      avatarAsset: 'assets/images/live/live_host_01.jpg',
    ),
    _LeaderboardDisplayItem(
      rank: 4,
      userId: 'creator_4',
      displayName: 'Creator 4',
      coins: 8500,
      avatarAsset: 'assets/images/live/live_host_04.jpg',
    ),
    _LeaderboardDisplayItem(
      rank: 5,
      userId: 'creator_5',
      displayName: 'Creator 5',
      coins: 7200,
      avatarAsset: 'assets/images/live/live_host_05.jpg',
    ),
    _LeaderboardDisplayItem(
      rank: 6,
      userId: 'creator_6',
      displayName: 'Creator 6',
      coins: 6100,
      avatarAsset: 'assets/images/live/live_host_02.jpg',
    ),
    _LeaderboardDisplayItem(
      rank: 7,
      userId: 'creator_7',
      displayName: 'Creator 7',
      coins: 4900,
      avatarAsset: 'assets/images/live/live_host_03.jpg',
    ),
    _LeaderboardDisplayItem(
      rank: 8,
      userId: 'creator_8',
      displayName: 'Creator 8',
      coins: 3800,
      avatarAsset: 'assets/images/live/live_host_06.jpg',
    ),
  ];

  static const List<_LeaderboardDisplayItem> _seedFamily = [
    _LeaderboardDisplayItem(
      rank: 1,
      userId: 'family_1',
      displayName: 'Family 1',
      coins: 45000,
      avatarAsset: 'assets/images/couples/couple_02.jpg',
    ),
    _LeaderboardDisplayItem(
      rank: 2,
      userId: 'family_2',
      displayName: 'Family 2',
      coins: 38000,
      avatarAsset: 'assets/images/couples/couple_03.jpg',
    ),
    _LeaderboardDisplayItem(
      rank: 3,
      userId: 'family_3',
      displayName: 'Family 3',
      coins: 29500,
      avatarAsset: 'assets/images/couples/couple_04.jpg',
    ),
    _LeaderboardDisplayItem(
      rank: 4,
      userId: 'family_4',
      displayName: 'Family 4',
      coins: 21000,
      avatarAsset: 'assets/images/couples/couple_05.jpg',
    ),
    _LeaderboardDisplayItem(
      rank: 5,
      userId: 'family_5',
      displayName: 'Family 5',
      coins: 16500,
      avatarAsset: 'assets/images/couples/couple_06.jpg',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  LeaderboardWindow get _currentWindow => switch (_selectedTimeframe) {
        0 => LeaderboardWindow.daily,
        1 => LeaderboardWindow.weekly,
        _ => LeaderboardWindow.lifetime,
      };

  Future<void> _load({bool force = false}) async {
    try {
      final repo = sl<LeaderboardRepository>();
      final snap = await repo.load(force: force, window: _currentWindow);
      if (mounted) {
        setState(() {
          _data = snap;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<_LeaderboardDisplayItem> _getItems() {
    if (_selectedCategory == 1) {
      return _seedFamily;
    }

    final realRows = _data?.rows(_currentWindow) ?? [];
    if (realRows.isNotEmpty) {
      return realRows.asMap().entries.map((e) {
        final idx = e.key;
        final row = e.value;
        return _LeaderboardDisplayItem(
          rank: row.rank > 0 ? row.rank : (idx + 1),
          userId: row.userId,
          displayName: row.displayName,
          avatarFileId: row.avatarFileId,
          avatarAsset: idx < _seedCreators.length
              ? _seedCreators[idx].avatarAsset
              : null,
          coins: row.coins,
        );
      }).toList();
    }

    // Default to rich seed creators matching screenshot reference
    return _seedCreators;
  }

  // Preserved for later if user wishes to enable profile navigation:
  // void _openProfile(_LeaderboardDisplayItem item) {
  //   if (item.userId.isEmpty) return;
  //   Navigator.of(context).push(
  //     MaterialPageRoute(
  //       builder: (_) => ProfileViewScreen(
  //         authId: item.userId,
  //         displayName: item.displayName,
  //       ),
  //     ),
  //   );
  // }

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
            // 1. Top Header Bar: Back Button + "Creators" | "Family" tabs
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        Icons.arrow_back,
                        color: vox.ink,
                        size: 24,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 8),
                    TapBounce(
                      onTap: () {
                        setState(() => _selectedCategory = 0);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 6),
                        child: Text(
                          'Creators',
                          style: TextStyle(
                            color: _selectedCategory == 0
                                ? vox.ink
                                : vox.muted,
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.2,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    TapBounce(
                      onTap: () {
                        setState(() => _selectedCategory = 1);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 6),
                        child: Text(
                          'Family',
                          style: TextStyle(
                            color: _selectedCategory == 1
                                ? vox.ink
                                : vox.muted,
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.2,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 2. Timeframe Filter Toggle matching "My Account > Top Gifters" page: Daily | Weekly | All Time
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    _buildTimeTab(0, 'Daily'),
                    _buildTimeTab(1, 'Weekly'),
                    _buildTimeTab(2, 'All Time'),
                  ],
                ),
              ),
            ),

            if (_loading)
              const LinearProgressIndicator(
                minHeight: 2,
                color: AppColors.brandPrimary,
                backgroundColor: Colors.transparent,
              ),

            // 3. Leaderboard Rows List
            Expanded(
              child: RefreshIndicator(
                color: AppColors.brandPrimary,
                backgroundColor: Theme.of(context).cardColor,
                onRefresh: () => _load(force: true),
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  itemCount: items.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 18),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return _LeaderboardRowTile(
                      item: item,
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeTab(int index, String title) {
    final isSelected = _selectedTimeframe == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_selectedTimeframe != index) {
            setState(() {
              _selectedTimeframe = index;
            });
            _load();
          }
        },
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFFA22CC) : Colors.transparent,
            borderRadius: BorderRadius.circular(24),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              color: isSelected ? Colors.white : const Color(0xFF9CA3AF),
              fontSize: 15,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              fontFamily: 'Roboto',
            ),
          ),
        ),
      ),
    );
  }
}

class _LeaderboardRowTile extends StatelessWidget {
  final _LeaderboardDisplayItem item;

  const _LeaderboardRowTile({
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final isDark = context.isDark;

    return SizedBox(
      height: 54,
      child: Row(
          children: [
            // 1. Rank Number (1, 2, 3...)
            SizedBox(
              width: 26,
              child: Text(
                '${item.rank}',
                style: TextStyle(
                  color: vox.ink,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
            const SizedBox(width: 14),

            // 2. Circular Creator Avatar
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? const Color(0xFF1E1A24)
                    : const Color(0xFFE5E7EB),
              ),
              clipBehavior: Clip.antiAlias,
              child: _buildAvatar(item, vox),
            ),
            const SizedBox(width: 16),

            // 3. Creator / Family Display Name
            Expanded(
              child: Text(
                item.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: vox.ink,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w400,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
            const SizedBox(width: 12),

            // 4. Gem Icon + Coin Count
            const Text(
              '💎',
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(width: 6),
            Text(
              '${item.coins}',
              style: TextStyle(
                color: vox.ink,
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                fontFamily: 'Roboto',
              ),
            ),
          ],
        ),
      );
  }

  Widget _buildAvatar(_LeaderboardDisplayItem item, AmoraLivColors vox) {
    if (item.avatarAsset != null && item.avatarAsset!.isNotEmpty) {
      return Image.asset(
        item.avatarAsset!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _fallbackIcon(vox),
      );
    }

    if (item.avatarFileId != null && item.avatarFileId!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: item.avatarFileId!,
        fit: BoxFit.cover,
        errorWidget: (context, url, error) => _fallbackIcon(vox),
      );
    }

    return _fallbackIcon(vox);
  }

  Widget _fallbackIcon(AmoraLivColors vox) {
    return Icon(
      Iconsax.user,
      color: vox.muted,
      size: 24,
    );
  }
}
