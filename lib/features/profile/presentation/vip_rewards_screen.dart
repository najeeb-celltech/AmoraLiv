import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'vip_3d_badge.dart';

class VipRewardsScreen extends StatefulWidget {
  const VipRewardsScreen({super.key});

  @override
  State<VipRewardsScreen> createState() => _VipRewardsScreenState();
}

class _VipRewardsScreenState extends State<VipRewardsScreen> {
  int _currentIndex = 0;
  late PageController _pageController;

  final List<Map<String, dynamic>> _tiers = [
    {'name': 'Rookie', 'color': Color(0xFFC47B54)},
    {'name': 'Bronze', 'color': Color(0xFFCD7F32)},
    {'name': 'Silver', 'color': Color(0xFF94A3B8)},
    {'name': 'Royal Gold', 'color': Color(0xFFF59E0B)},
    {'name': 'Imperial Platinum', 'color': Color(0xFF38BDF8)},
    {'name': 'Diamond', 'color': Color(0xFFE11D48)},
    {'name': 'Amora Black', 'color': Color(0xFFA855F7)},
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
                        child: AnimatedScale(
                          duration: Duration(milliseconds: 200),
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
                      );
                    },
                  ),
                ),
                
                SizedBox(height: 48),
                
                // Progress Section
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _currentIndex == 6 ? 'All Benefits Unlocked' : 'Progress to Next Level',
                            style: TextStyle(
                              color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Roboto',
                            ),
                          ),
                          Text(
                            _currentIndex == 6
                                ? '100%'
                                : '${((_currentIndex + 1) / _tiers.length * 100).round()}%',
                            style: TextStyle(
                              color: Color(0xFFFDB933),
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Roboto',
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24),
                      
                      // Progress Dots & Lock
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: List.generate(_tiers.length, (index) {
                                final bool isReached = index <= _currentIndex;
                                return AnimatedContainer(
                                  duration: Duration(milliseconds: 200),
                                  width: isReached ? 9 : 8,
                                  height: isReached ? 9 : 8,
                                  decoration: BoxDecoration(
                                    color: isReached ? Color(0xFFFDB933) : Color(0xFFD1D5DB),
                                    shape: BoxShape.circle,
                                  ),
                                );
                              }),
                            ),
                          ),
                          SizedBox(width: 16),
                          AnimatedContainer(
                            duration: Duration(milliseconds: 250),
                            padding: EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: _currentIndex == 6 ? Color(0xFFFDB933) : Color(0xFF888B94),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: context.amoraliv.ink.withValues(alpha: 0.15),
                                  blurRadius: 8,
                                  offset: Offset(0, 4),
                                )
                              ],
                            ),
                            child: Icon(
                              _currentIndex == 6 ? Icons.lock_open_rounded : Icons.lock_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ],
                      ),
                      
                      SizedBox(height: 24),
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
    final double badgeSize = isActive ? 122.0 : 96.0;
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
            color: isActive ? (context.isDark ? Colors.white : Color(0xFF1E1E1E)) : Color(0xFF9CA3AF),
            fontSize: isActive ? 15 : 13,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
            fontFamily: 'Roboto',
          ),
        ),
      ],
    );
  }
}
