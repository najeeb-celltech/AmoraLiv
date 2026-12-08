import 'package:flutter/material.dart';
import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_icons.dart';
import 'package:flutter/services.dart';
import '../../wallet/data/wallet_repository.dart';
import 'vip_3d_badge.dart';

class VipRewardsScreen extends StatefulWidget {
  const VipRewardsScreen({super.key});

  @override
  State<VipRewardsScreen> createState() => _VipRewardsScreenState();
}

class _VipRewardsScreenState extends State<VipRewardsScreen> {
  int _currentIndex = 0;
  int _userCoins = 0;
  late PageController _pageController;
  bool _precachedBgs = false;

  final List<Map<String, dynamic>> _tiers = [
    {
      'name': 'Rookie',
      'color': Color(0xFFC47B54),
      'requiredCoins': 0,
      'bgAsset': 'assets/images/vip_bg_rookie.png',
    },
    {
      'name': 'Bronze',
      'color': Color(0xFFCD7F32),
      'requiredCoins': 10000,
      'bgAsset': 'assets/images/vip_bg_bronze.png',
    },
    {
      'name': 'Silver',
      'color': Color(0xFF94A3B8),
      'requiredCoins': 50000,
      'bgAsset': 'assets/images/vip_bg_silver.png',
    },
    {
      'name': 'Royal Gold',
      'color': Color(0xFFF59E0B),
      'requiredCoins': 150000,
      'bgAsset': 'assets/images/vip_bg_royal_gold.png',
    },
    {
      'name': 'Imperial Platinum',
      'color': Color(0xFF38BDF8),
      'requiredCoins': 500000,
      'bgAsset': 'assets/images/vip_bg_imperial_platinum.png',
    },
    {
      'name': 'Diamond',
      'color': Color(0xFFE11D48),
      'requiredCoins': 1500000,
      'bgAsset': 'assets/images/vip_bg_diamond.png',
    },
    {
      'name': 'Amora Black',
      'color': Color(0xFFA855F7),
      'requiredCoins': 5000000,
      'bgAsset': 'assets/images/vip_bg_amora_black.png',
    },
  ];

  final List<Map<String, String>> _benefits = const [
    {'title': 'Avatar Gift', 'subtitle': 'Send a Gift of your VIP Status icon'},
    {'title': 'Invisible Mode', 'subtitle': 'Watch live streams anonymously'},
    {'title': 'Custom Gift', 'subtitle': 'Create your own Gift each month'},
    {'title': 'Status Gifts', 'subtitle': 'Get a free Gift every week'},
    {
      'title': 'Coin Coupons',
      'subtitle': 'Extra Coins on selected offers monthly',
    },
    {'title': 'VIP Manager', 'subtitle': 'Access personal support anytime'},
    {
      'title': 'VIP a Friend',
      'subtitle': "Upgrade your friend's Status each month",
    },
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(
      initialPage: _currentIndex,
      viewportFraction: 0.42,
    );
    _loadUserCoins();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precachedBgs) {
      _precachedBgs = true;
      for (final tier in _tiers) {
        final asset = tier['bgAsset'] as String?;
        if (asset != null && asset.isNotEmpty) {
          precacheImage(AssetImage(asset), context).catchError((_) {});
        }
      }
    }
  }

  Future<void> _loadUserCoins() async {
    try {
      if (sl.isRegistered<WalletRepository>()) {
        final wallet = await sl<WalletRepository>().loadWallet();
        if (mounted) {
          setState(() {
            _userCoins = wallet.coinBalance;
          });
        }
      }
    } catch (_) {}
  }

  String _formatCoins(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
  }

  Color _tierColorAt(double page) {
    if (_tiers.isEmpty) return const Color(0xFFFA22CC);
    final int index1 = page.floor().clamp(0, _tiers.length - 1);
    final int index2 = page.ceil().clamp(0, _tiers.length - 1);
    final double t = (page - index1).clamp(0.0, 1.0);
    final Color c1 = _tiers[index1]['color'] as Color;
    final Color c2 = _tiers[index2]['color'] as Color;
    return Color.lerp(c1, c2, t) ?? c1;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.isDark;
    final double statusBarHeight = MediaQuery.of(context).padding.top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: isDark
            ? Theme.of(context).scaffoldBackgroundColor
            : const Color(0xFFF9FAFB),
        body: Stack(
          children: [
            SingleChildScrollView(
              child: Stack(
                children: [
                  // Tier Top Background Effect (scrolls with the page)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _pageController,
                        builder: (context, _) {
                          final double maxPage = (_tiers.length - 1).toDouble();
                          final double page = (_pageController.hasClients &&
                                  _pageController.position.haveDimensions)
                              ? (_pageController.page ?? _currentIndex.toDouble())
                                  .clamp(0.0, maxPage)
                              : _currentIndex.toDouble().clamp(0.0, maxPage);

                          final int i1 = page.floor().clamp(0, _tiers.length - 1);
                          final int i2 = page.ceil().clamp(0, _tiers.length - 1);
                          final double t = Curves.easeInOutCubic.transform(
                            (page - i1).clamp(0.0, 1.0),
                          );

                          if (i1 == i2 || t <= 0.001) {
                            return _buildTierTopBackground(
                              _tiers[i1]['bgAsset'] as String,
                              index: i1,
                              isDark: isDark,
                            );
                          }

                          if (t >= 0.999) {
                            return _buildTierTopBackground(
                              _tiers[i2]['bgAsset'] as String,
                              index: i2,
                              isDark: isDark,
                            );
                          }

                          return Stack(
                            children: [
                              Opacity(
                                opacity: i1 == 0 ? (1.0 - t) : 1.0,
                                child: _buildTierTopBackground(
                                  _tiers[i1]['bgAsset'] as String,
                                  index: i1,
                                  isDark: isDark,
                                ),
                              ),
                              Opacity(
                                opacity: t,
                                child: _buildTierTopBackground(
                                  _tiers[i2]['bgAsset'] as String,
                                  index: i2,
                                  isDark: isDark,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(
                      top: statusBarHeight + 16.0,
                      bottom: 120,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                  // Tiers Section (Swipeable)
                SizedBox(
                  height: 172,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _tiers.length,
                    onPageChanged: (index) {
                      setState(() {
                        _currentIndex = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      final tier = _tiers[index];
                      return AnimatedBuilder(
                        animation: _pageController,
                        builder: (context, _) {
                          final double page = (_pageController.hasClients &&
                                  _pageController.position.haveDimensions)
                              ? (_pageController.page ??
                                  _currentIndex.toDouble())
                              : _currentIndex.toDouble();

                          final double dist =
                              (page - index).abs().clamp(0.0, 1.0);

                          // Smooth continuous transition:
                          // Active center badge (dist == 0): scale = 1.0, opacity = 1.0
                          // Side badges (dist == 1): scale = 0.52 (very small), opacity = 0.18 (less visible)
                          final double scale = 1.0 - (0.48 * dist);
                          final double opacity = 1.0 - (0.82 * dist);
                          final bool isSelected = index == _currentIndex;

                          return Center(
                            child: Opacity(
                              opacity: opacity.clamp(0.0, 1.0),
                              child: Transform.scale(
                                scale: scale,
                                child: GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    _pageController.animateToPage(
                                      index,
                                      duration:
                                          const Duration(milliseconds: 300),
                                      curve: Curves.easeInOut,
                                    );
                                  },
                                  child: _buildTierItem(
                                    tier['name'] as String,
                                    tier['color'] as Color,
                                    isSelected,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),

                SizedBox(height: 48),

                // Progress Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProgressContent(context.isDark),
                      const SizedBox(height: 24),
                      Divider(
                        color: context.isDark
                            ? Color(0xFF262626)
                            : Color(0xFFE5E7EB),
                        thickness: 1,
                      ),
                      SizedBox(height: 24),

                      // Benefits Header
                      Text(
                        'Benefits',
                        style: TextStyle(
                          color: context.isDark
                              ? Colors.white
                              : Color(0xFF1E1E1E),
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Roboto',
                        ),
                      ),

                      SizedBox(height: 32),

                      // Benefits List
                      for (int i = 0; i < _benefits.length; i++)
                        _buildBenefitItem(
                          _benefits[i]['title']!,
                          _benefits[i]['subtitle']!,
                          isUnlocked: i <= _currentIndex,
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

          // Floating Bottom Button
          Positioned(
            left: 20,
            right: 20,
            bottom: 32,
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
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
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(28),
                  onTap: () {},
                  child: Center(
                    child: Text(
                      'Invite Creators',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

  Widget _buildTierTopBackground(
    String assetPath, {
    required int index,
    required bool isDark,
  }) {
    final Widget image = AspectRatio(
      aspectRatio: 1.5,
      child: Image.asset(
        assetPath,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );

    // Non-Rookie backgrounds use a white bottom fade designed for light theme;
    // in dark mode, soften their lower fade so white tier labels remain crisp.
    if (isDark && index > 0) {
      return ShaderMask(
        shaderCallback: (Rect bounds) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white,
            Colors.white,
            Colors.transparent,
          ],
          stops: [0.0, 0.36, 0.78],
        ).createShader(bounds),
        blendMode: BlendMode.dstIn,
        child: image,
      );
    }

    return image;
  }

  Widget _buildBenefitItem(
    String title,
    String subtitle, {
    required bool isUnlocked,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 32),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: isUnlocked
                        ? (context.isDark ? Colors.white : Color(0xFF1E1E1E))
                        : (context.isDark ? Colors.white54 : Color(0xFF9CA3AF)),
                    fontSize: 16,
                    fontWeight: isUnlocked ? FontWeight.w500 : FontWeight.w400,
                    fontFamily: 'Roboto',
                    height: 1.15,
                  ),
                ),
                SizedBox(height: 1),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: isUnlocked
                        ? (context.isDark
                              ? Color(0xFF9CA3AF)
                              : Color(0xFF6B7280))
                        : (context.isDark
                              ? Color(0xFF6B7280)
                              : Color(0xFFB0B7C3)),
                    fontSize: 13,
                    fontFamily: 'Roboto',
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              isUnlocked ? Icons.star_rounded : Icons.lock_rounded,
              key: ValueKey<bool>(isUnlocked),
              color: isUnlocked
                  ? const Color(0xFFFDB933)
                  : const Color(0xFF9CA3AF),
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTierItem(String name, Color color, bool isActive) {
    const double badgeSize = 122.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: badgeSize,
          height: badgeSize,
          child: Vip3DBadge(
            tierName: name,
            isActive: isActive,
            size: badgeSize,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          name,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: isActive
                ? (context.isDark ? Colors.white : const Color(0xFF1E1E1E))
                : const Color(0xFF9CA3AF),
            fontSize: isActive ? 15 : 13,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
            fontFamily: 'Roboto',
          ),
        ),
      ],
    );
  }

  Widget _buildProgressContent(bool isDark) {
    final bool isMaxTier = _currentIndex >= _tiers.length - 1;
    final Map<String, dynamic> nextTier = isMaxTier
        ? _tiers.last
        : _tiers[_currentIndex + 1];
    final String nextTierName = nextTier['name'] as String;
    final int targetCoins = nextTier['requiredCoins'] as int;
    final int neededCoins = (targetCoins - _userCoins).clamp(0, targetCoins);
    final double progress = targetCoins > 0
        ? (_userCoins / targetCoins).clamp(0.0, 1.0)
        : 1.0;
    final int progressPercent = (progress * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title Row: Next Title + Target Coins
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                isMaxTier ? 'All Titles Unlocked' : 'Progress to $nextTierName',
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AmoraCoinIcon(size: 16),
                const SizedBox(width: 5),
                Text(
                  isMaxTier
                      ? 'Max Level'
                      : '${_formatCoins(targetCoins)} Coins',
                  style: const TextStyle(
                    color: Color(0xFFFDB933),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Roboto',
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Clean Progress Bar
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 6,
            child: Stack(
              children: [
                Container(
                  color: isDark
                      ? const Color(0xFF262626)
                      : const Color(0xFFE5E7EB),
                ),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress,
                  child: AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, _) {
                      final double page =
                          (_pageController.hasClients &&
                              _pageController.position.haveDimensions)
                          ? (_pageController.page ?? _currentIndex.toDouble())
                          : _currentIndex.toDouble();
                      final Color tierColor = _tierColorAt(page);
                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              tierColor,
                              Color.lerp(tierColor, Colors.white, 0.25) ??
                                  tierColor,
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Subtext Row: Coins Needed + Percentage
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                isMaxTier
                    ? 'Supreme VIP status achieved'
                    : '${_formatCoins(neededCoins)} coins needed to unlock',
                style: TextStyle(
                  color: isDark
                      ? const Color(0xFF9CA3AF)
                      : const Color(0xFF6B7280),
                  fontSize: 13,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
            Text(
              '$progressPercent%',
              style: TextStyle(
                color: isDark
                    ? const Color(0xFF9CA3AF)
                    : const Color(0xFF6B7280),
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFamily: 'Roboto',
              ),
            ),
          ],
        ),
      ],
    );
  }
}
