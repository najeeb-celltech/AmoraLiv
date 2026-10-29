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

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1A2E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? const Color(0xFF2E2A42)
              : const Color(0xFFE5E7EB),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Title + Target Coins Pill
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isMaxTier ? 'Royalty Level' : 'Next Title to Unlock',
                      style: TextStyle(
                        color: isDark
                            ? const Color(0xFF9CA3AF)
                            : const Color(0xFF6B7280),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isMaxTier ? 'All Titles Unlocked' : nextTierName,
                      style: TextStyle(
                        color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDB933).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFFDB933).withValues(alpha: 0.4),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.monetization_on_rounded,
                      size: 15,
                      color: Color(0xFFFDB933),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${_formatCoins(targetCoins)} Coins',
                      style: const TextStyle(
                        color: Color(0xFFFDB933),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 8,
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
          const SizedBox(height: 12),

          // Bottom Info Row: Coins needed + Percentage
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  isMaxTier
                      ? 'Supreme VIP Status • Max privileges'
                      : (neededCoins > 0
                          ? '${_formatCoins(neededCoins)} coins needed to unlock'
                          : '$nextTierName unlocked!'),
                  style: TextStyle(
                    color: isDark
                        ? const Color(0xFF9CA3AF)
                        : const Color(0xFF6B7280),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Roboto',
                  ),
                ),
              ),
              Text(
                '$progressPercent%',
                style: const TextStyle(
                  color: Color(0xFFFDB933),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Roboto',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Tier Milestone Dots & Lock Icon
          Row(
            children: [
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(_tiers.length, (index) {
                    final bool isReached = index <= _currentIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: isReached ? 9 : 8,
                      height: isReached ? 9 : 8,
                      decoration: BoxDecoration(
                        color: isReached
                            ? const Color(0xFFFDB933)
                            : (isDark
                                ? const Color(0xFF3A364E)
                                : const Color(0xFFD1D5DB)),
                        shape: BoxShape.circle,
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(width: 14),
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: isMaxTier
                      ? const Color(0xFFFDB933)
                      : const Color(0xFF888B94),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isMaxTier
                      ? Icons.lock_open_rounded
                      : Icons.lock_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
