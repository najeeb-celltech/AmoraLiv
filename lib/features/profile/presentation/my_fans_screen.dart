import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'package:flutter/services.dart';

class MyFansScreen extends StatefulWidget {
  const MyFansScreen({super.key});

  @override
  State<MyFansScreen> createState() => _MyFansScreenState();
}

class _PlanData {
  final String title;
  final List<String> perks;
  int coins;

  _PlanData(this.title, this.perks, this.coins);
}

class _MyFansScreenState extends State<MyFansScreen> {
  bool _showPlans = true;
  int _currentPage = 0;
  final PageController _pageController = PageController();

  final List<_PlanData> _plans = [
    _PlanData('Fan', ['Basic access', 'Monthly updates', 'Community chat'], 100),
    _PlanData('Superfan', ['All Fan perks', 'Weekly updates', 'Priority chat'], 250),
    _PlanData('Exclusive Fan', ['All Superfan perks', 'Daily updates', 'Private 1-on-1 chat'], 500),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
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
          'My Fans',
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
            padding: EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top "My Plans" and "Hide" section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'My Plans',
                      style: TextStyle(
                        color: context.isDark ? Colors.white : Color(0xFF333333),
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        fontFamily: 'Roboto',
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _showPlans = !_showPlans;
                        });
                      },
                      child: Row(
                        children: [
                          Text(
                            _showPlans ? 'Hide' : 'Show',
                            style: TextStyle(
                              color: context.isDark ? Colors.white : Color(0xFF333333),
                              fontSize: 16,
                              fontFamily: 'Roboto',
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            _showPlans ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                            color: context.isDark ? Colors.white : Color(0xFF333333),
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                if (_showPlans) ...[
                  SizedBox(height: 16),
                  
                  // Cards PageView
                  SizedBox(
                    height: 280,
                    child: PageView.builder(
                      controller: _pageController,
                      onPageChanged: (index) {
                        setState(() {
                          _currentPage = index;
                        });
                      },
                      itemCount: _plans.length,
                      itemBuilder: (context, index) {
                        return _buildPlanCard(_plans[index]);
                      },
                    ),
                  ),
                  
                  SizedBox(height: 16),
                  // Carousel dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_plans.length, (index) {
                      return Container(
                        margin: EdgeInsets.symmetric(horizontal: 4),
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? Color(0xFFFA22CC)
                              : Colors.grey.shade400,
                          shape: BoxShape.circle,
                        ),
                      );
                    }),
                  ),
                ],
                
                SizedBox(height: 60),
                
                // Empty state
                Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.favorite_border_rounded,
                        size: 80,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'You have no fans yet',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 18,
                          fontFamily: 'Roboto',
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Add some padding at the bottom so the button doesn't overlap content
                SizedBox(height: 100),
              ],
            ),
          ),
          
          // Floating Bottom Button
          Positioned(
            left: 20,
            right: 20,
            bottom: 30,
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
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(28),
                  onTap: () {
                    // Action for make exclusive posts
                  },
                  child: Center(
                    child: Text(
                      'Make Exclusive Posts',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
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

  Widget _buildPlanCard(_PlanData plan) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 4), // Small margin for page view
      decoration: BoxDecoration(
        color: Color(0xFF222222),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            plan.title,
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w500,
              fontFamily: 'Roboto',
            ),
          ),
          SizedBox(height: 20),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: plan.perks.map((perk) {
                return Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: _buildChecklistItem(perk),
                );
              }).toList(),
            ),
          ),
          
          // Bottom row of card
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Color(0xFFFFC107),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '₹',
                        style: TextStyle(
                          color: context.amoraliv.ink,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    '${plan.coins} coins/month',
                    style: TextStyle(
                      color: Color(0xFFFFD700),
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: () => _showChangePriceSheet(plan),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Color(0xFF333333),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Change',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChecklistItem(String text) {
    return Row(
      children: [
        Icon(
          Icons.check_circle,
          color: Color(0xFFFA22CC),
          size: 20,
        ),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontFamily: 'Roboto',
            ),
          ),
        ),
      ],
    );
  }
  void _showChangePriceSheet(_PlanData plan) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.isDark
          ? context.amoraliv.card
          : Theme.of(context).scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return _ChangePriceSheet(
          currentPrice: plan.coins,
          onPriceChanged: (newPrice) {
            setState(() {
              plan.coins = newPrice;
            });
            Navigator.of(ctx).pop();
          },
        );
      },
    );
  }
}

class _ChangePriceSheet extends StatefulWidget {
  final int currentPrice;
  final ValueChanged<int> onPriceChanged;

  const _ChangePriceSheet({
    required this.currentPrice,
    required this.onPriceChanged,
  });

  @override
  State<_ChangePriceSheet> createState() => _ChangePriceSheetState();
}

class _ChangePriceSheetState extends State<_ChangePriceSheet> {
  late int _selectedPrice;
  final List<int> _options = [299, 499, 699];

  @override
  void initState() {
    super.initState();
    _selectedPrice = widget.currentPrice;
    if (!_options.contains(_selectedPrice)) {
      _options.add(_selectedPrice);
      _options.sort();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: context.amoraliv.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            SizedBox(height: 16),
            Text(
              'Change Price',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: 'Roboto',
                color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
              ),
            ),
            SizedBox(height: 24),
            ..._options.map((price) {
              final isSelected = price == _selectedPrice;
              return InkWell(
                onTap: () {
                  setState(() {
                    _selectedPrice = price;
                  });
                  Future.delayed(Duration(milliseconds: 150), () {
                    if (mounted) widget.onPriceChanged(price);
                  });
                },
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: context.amoraliv.border,
                        width: 1,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: Color(0xFFFFC107),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Icon(
                            Icons.favorite_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '$price/Month',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Roboto',
                            color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                          ),
                        ),
                      ),
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? Color(0xFFFA22CC) : Colors.grey.shade300,
                            width: 2,
                          ),
                        ),
                        child: isSelected
                            ? Center(
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: Color(0xFFFA22CC),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              );
            }),
            SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  side: BorderSide(color: context.isDark ? Color(0xFF262626) : Color(0xFFE5E7EB), width: 1.5),
                ),
                child: Text(
                  'Disable Plan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Roboto',
                    color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
