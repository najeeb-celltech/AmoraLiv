import 'package:flutter/material.dart';
import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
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

  final List<Map<String, dynamic>> _tiers = [
    {'name': 'Rookie', 'color': Color(0xFFC47B54), 'requiredCoins': 0},
    {'name': 'Bronze', 'color': Color(0xFFCD7F32), 'requiredCoins': 10000},
    {'name': 'Silver', 'color': Color(0xFF94A3B8), 'requiredCoins': 50000},
    {'name': 'Royal Gold', 'color': Color(0xFFF59E0B), 'requiredCoins': 150000},
    {'name': 'Imperial Platinum', 'color': Color(0xFF38BDF8), 'requiredCoins': 500000},
    {'name': 'Diamond', 'color': Color(0xFFE11D48), 'requiredCoins': 1500000},
    {'name': 'Amora Black', 'color': Color(0xFFA855F7), 'requiredCoins': 5000000},
  ];

  final List<Map<String, String>> _benefits = const [
    {
      'title': 'Avatar Gift',
      'subtitle': 'Send a Gift of your VIP Status icon',
    },
    {
      'title': 'Invisible Mode',
      'subtitle': 'Watch live streams anonymously',
    },
    {
      'title': 'Custom Gift',
      'subtitle': 'Create your own Gift each month',
    },
    {
      'title': 'Status Gifts',
      'subtitle': 'Get a free Gift every week',
    },
    {
      'title': 'Coin Coupons',
      'subtitle': 'Extra Coins on selected offers monthly',
    },
    {
      'title': 'VIP Manager',
      'subtitle': 'Access personal support anytime',
    },
    {
      'title': 'VIP a Friend',
      'subtitle': "Upgrade your friend's Status each month",
    },
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex, viewportFraction: 0.42);
    _loadUserCoins();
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
    return Scaffold(
      backgroundColor: context.isDark ? Theme.of(context).scaffoldBackgroundColor : Color(0xFFF9FAFB),
      appBar: AppBar(
        backgroundColor: Color(0xFFFA22CC),
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'VIP Royalty Rewards',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Roboto',
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        titleSpacing: 0,
        centerTitle: false,
      ),
      body: Stack(
        children: [
          // Tier-based gradient glow at the top (smoothly blends while swiping)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 340,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _pageController,
                builder: (context, _) {
                  final double page = (_pageController.hasClients &&
                          _pageController.position.haveDimensions)
                      ? (_pageController.page ?? _currentIndex.toDouble())
                      : _currentIndex.toDouble();
                  final Color tierColor = _tierColorAt(page);
                  final bool isDark = context.isDark;
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      // Vertical wash fading into the page background
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              tierColor.withValues(alpha: isDark ? 0.45 : 0.32),
                              tierColor.withValues(alpha: isDark ? 0.18 : 0.12),
                              tierColor.withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 0.5, 1.0],
                          ),
                        ),
                      ),
                      // Soft radial glow behind the centered badge
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0.0, -0.32),
                            radius: 0.85,
                            colors: [
                              tierColor.withValues(alpha: isDark ? 0.40 : 0.28),
                              tierColor.withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 1.0],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          SingleChildScrollView(
            padding: EdgeInsets.only(bottom: 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 32),
                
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
                      final bool isSelected = index == _currentIndex;
                      return Center(
                        child: AnimatedOpacity(
                          duration: const Duration(milliseconds: 200),
                          opacity: isSelected ? 1.0 : 0.35,
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 200),
                            scale: isSelected ? 1.0 : 0.8, // subtle scale effect
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                _pageController.animateToPage(
                                  index,
                                  duration: const Duration(milliseconds: 300),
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
                      Divider(color: context.isDark ? Color(0xFF2A2740) : Color(0xFFE5E7EB), thickness: 1),
                      SizedBox(height: 24),
                      
                      // Benefits Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Benefits',
                            style: TextStyle(
                              color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Roboto',
                            ),
                          ),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: context.isDark ? Color(0xFF3A3A3C) : Color(0xFFE5E7EB)),
                            ),
                            child: Text(
                              'View All',
                              style: TextStyle(
                                color: Color(0xFF6B7280),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Roboto',
                              ),
                            ),
                          ),
                        ],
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
                  colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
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
    );
  }

  Widget _buildBenefitItem(String title, String subtitle, {required bool isUnlocked}) {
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
                        ? (context.isDark ? Color(0xFF9CA3AF) : Color(0xFF6B7280))
                        : (context.isDark ? Color(0xFF6B7280) : Color(0xFFB0B7C3)),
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
              color: isUnlocked ? const Color(0xFFFDB933) : const Color(0xFF9CA3AF),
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
            color: isActive ? (context.isDark ? Colors.white : const Color(0xFF1E1E1E)) : const Color(0xFF9CA3AF),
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
                const Icon(
                  Icons.monetization_on_rounded,
                  size: 16,
                  color: Color(0xFFFDB933),
                ),
                const SizedBox(width: 4),
                Text(
                  isMaxTier ? 'Max Level' : '${_formatCoins(targetCoins)} Coins',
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
                      ? const Color(0xFF2A2740)
                      : const Color(0xFFE5E7EB),
                ),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress,
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFFFA22CC),
                          Color(0xFFFDB933),
                        ],
                      ),
                    ),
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
