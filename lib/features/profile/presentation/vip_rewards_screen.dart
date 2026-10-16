import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';

class VipRewardsScreen extends StatefulWidget {
  const VipRewardsScreen({super.key});

  @override
  State<VipRewardsScreen> createState() => _VipRewardsScreenState();
}

class _VipRewardsScreenState extends State<VipRewardsScreen> {
  int _currentIndex = 0;
  late PageController _pageController;

  final List<Map<String, dynamic>> _tiers = [
    {'name': 'Rookie', 'color': Color(0xFF6B7280)},
    {'name': 'Bronze', 'color': Color(0xFFC47B54)},
    {'name': 'Silver', 'color': Color(0xFF888B94)},
    {'name': 'Gold', 'color': Color(0xFFFDB933)},
    {'name': 'Platinum', 'color': Color(0xFFE5E4E2)},
    {'name': 'Diamond', 'color': Color(0xFFB9F2FF)},
    {'name': 'Amora Black', 'color': Color(0xFF1E1E1E)},
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex, viewportFraction: 0.33);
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
        actions: [
          IconButton(
            icon: Icon(Icons.help_outline_rounded, color: Colors.white),
            onPressed: () {},
          ),
        ],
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
                  height: 120,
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
                      return Center(
                        child: AnimatedScale(
                          duration: Duration(milliseconds: 200),
                          scale: index == _currentIndex ? 1.0 : 0.8, // subtle scale effect
                          child: _buildTierItem(
                            tier['name'] as String,
                            tier['color'] as Color,
                            index == _currentIndex,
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
                            'Progress to Next Level',
                            style: TextStyle(
                              color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Roboto',
                            ),
                          ),
                          Text(
                            '0%',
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
                                final bool isSelected = index == _currentIndex;
                                return Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: isSelected ? Color(0xFFFDB933) : Color(0xFFD1D5DB),
                                    shape: BoxShape.circle,
                                  ),
                                );
                              }),
                            ),
                          ),
                          SizedBox(width: 16),
                          Container(
                            padding: EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Color(0xFF888B94),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: context.amoraliv.ink.withValues(alpha: 0.15),
                                  blurRadius: 8,
                                  offset: Offset(0, 4),
                                )
                              ],
                            ),
                            child: Icon(Icons.lock_rounded, color: Colors.white, size: 16),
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
                      _buildBenefitItem('Avatar Gift', 'Send a Gift of your VIP Status icon', isUnlocked: true),
                      _buildBenefitItem('Invisible Mode', 'Watch live streams anonymously', isUnlocked: false),
                      _buildBenefitItem('Custom Gift', 'Create your own Gift each month', isUnlocked: false),
                      _buildBenefitItem('Status Gifts', 'Get a free Gift every week', isUnlocked: false),
                      _buildBenefitItem('Coin Coupons', 'Extra Coins on selected offers monthly', isUnlocked: false),
                      _buildBenefitItem('VIP Manager', 'Access personal support anytime', isUnlocked: false),
                      _buildBenefitItem('VIP a Friend', 'Upgrade your friend\'s Status each month', isUnlocked: false),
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
                    color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    fontFamily: 'Roboto',
                    height: 1.15,
                  ),
                ),
                SizedBox(height: 1),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 13,
                    fontFamily: 'Roboto',
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 16),
          Icon(
            isUnlocked ? Icons.star_rounded : Icons.lock_rounded,
            color: Color(0xFF9CA3AF),
            size: 20,
          ),
        ],
      ),
    );
  }

  Widget _buildTierItem(String name, Color color, bool isActive) {
    final double size = isActive ? 80.0 : 64.0;
    return Column(
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withValues(alpha: 0.7), color],
            ),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.4),
                      blurRadius: 16,
                      offset: Offset(0, 8),
                    )
                  ]
                : [],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.radio_button_unchecked, color: Colors.white, size: isActive ? 24 : 18),
              SizedBox(height: 2),
              Icon(Icons.star_rounded, color: Colors.white.withValues(alpha: 0.6), size: isActive ? 20 : 16),
            ],
          ),
        ),
        SizedBox(height: 12),
        Text(
          name,
          style: TextStyle(
            color: isActive ? (context.isDark ? Colors.white : Color(0xFF1E1E1E)) : Color(0xFF9CA3AF),
            fontSize: isActive ? 16 : 14,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
            fontFamily: 'Roboto',
          ),
        ),
      ],
    );
  }
}
