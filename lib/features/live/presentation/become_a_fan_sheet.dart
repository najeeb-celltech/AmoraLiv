import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/tap_bounce.dart';
import '../data/live_repository.dart';

class FanPlan {
  final String title;
  final int coins;
  final List<String> perks;
  final Color? headerColor;
  final LinearGradient? headerGradient;

  const FanPlan({
    required this.title,
    required this.coins,
    required this.perks,
    this.headerColor,
    this.headerGradient,
  });
}

class BecomeAFanSheet extends ConsumerStatefulWidget {
  final LiveRoom room;
  final void Function(FanPlan plan) onBecomeFan;

  const BecomeAFanSheet({
    super.key,
    required this.room,
    required this.onBecomeFan,
  });

  @override
  ConsumerState<BecomeAFanSheet> createState() => _BecomeAFanSheetState();
}

class _BecomeAFanSheetState extends ConsumerState<BecomeAFanSheet> {
  int _currentIndex = 0;
  late final PageController _pageController;

  static const List<FanPlan> plans = [
    FanPlan(
      title: 'Fan',
      coins: 100,
      perks: [
        'Basic access',
        'Monthly updates',
        'Community chat',
      ],
    ),
    FanPlan(
      title: 'Superfan',
      coins: 250,
      perks: [
        'All Fan perks',
        'Weekly updates',
        'Priority chat',
      ],
    ),
    FanPlan(
      title: 'Exclusive Fan',
      coins: 500,
      perks: [
        'All Superfan perks',
        'Daily updates',
        'Private 1-on-1 chat',
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _buttonLabel(int index) {
    switch (index) {
      case 0:
        return 'Become a Fan';
      case 1:
        return 'Become a Superfan';
      case 2:
        return 'Become an Exclusive Fan';
      default:
        return 'Become a ${plans[index].title}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Container(
      constraints: BoxConstraints(
        maxHeight: screenHeight * 0.90,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF16151E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 20,
            offset: Offset(0, -6),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomInset + 12),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Creator name with flair icons matching reference
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    '💢💢 ${widget.room.hostName} 💫❤️🧿',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Roboto',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Carousel of Plans (Smooth swipe responsive)
            SizedBox(
              height: 235,
              child: PageView.builder(
                controller: _pageController,
                itemCount: plans.length,
                onPageChanged: (i) => setState(() => _currentIndex = i),
                itemBuilder: (ctx, index) {
                  final plan = plans[index];
                  return _buildPlanCard(plan);
                },
              ),
            ),

            const SizedBox(height: 12),

            // Carousel dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                plans.length,
                (i) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentIndex == i
                        ? const Color(0xFFFA22CC)
                        : Colors.grey.shade600,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Dynamic Bottom Button: "★ Become a Fan" / "★ Become a Superfan" / "★ Become an Exclusive Fan"
            TapBounce(
              onTap: () {
                widget.onBecomeFan(plans[_currentIndex]);
              },
              child: Container(
                height: 48,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFA22CC).withValues(alpha: 0.45),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.favorite_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: child,
                      ),
                      child: Text(
                        _buttonLabel(_currentIndex),
                        key: ValueKey<int>(_currentIndex),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Roboto',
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
    );
  }

  Widget _buildPlanCard(FanPlan plan) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4), // Small margin for page view
      decoration: BoxDecoration(
        color: const Color(0xFF222222),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            plan.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w500,
              fontFamily: 'Roboto',
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: plan.perks.map((perk) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _buildChecklistItem(perk),
                );
              }).toList(),
            ),
          ),
          
          // Bottom row of card
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFC107),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text(
                    '₹',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${plan.coins} coins/month',
                style: const TextStyle(
                  color: Color(0xFFFFD700),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Roboto',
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
        const Icon(
          Icons.check_circle,
          color: Color(0xFFFA22CC),
          size: 18,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14.5,
              fontFamily: 'Roboto',
            ),
          ),
        ),
      ],
    );
  }
}

/// Opens the coin/subscription payment confirmation modal matching the coins page
void showFanSubscriptionPayModal({
  required BuildContext context,
  required LiveRoom room,
  required FanPlan plan,
  required VoidCallback onPaymentComplete,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1C1A2A) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Drag handle pill
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF3A3A3C)
                      : const Color(0xFF9E9E9E),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              const SizedBox(height: 18),

              // 2. Selected Offer Pill Card
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF252236)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF3A3650)
                        : const Color(0xFFE5E5E5),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    // Gold Coin Circle
                    Container(
                      width: 22,
                      height: 22,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFFFC700),
                      ),
                      child: Center(
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFE5A800),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Coin Amount
                    Text(
                      '${plan.coins}',
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                      ),
                    ),

                    const SizedBox(width: 10),

                    // Bonus Pill Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDE8EE),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '${plan.title} Tier',
                        style: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFA22CC),
                        ),
                      ),
                    ),

                    const Spacer(),

                    // Price
                    Text(
                      '₹${plan.coins}.00',
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // 3. "In-App" Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'In-App',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFA22CC).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Monthly',
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFFA22CC),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 4. "Play market" Payment Method Row
              Row(
                children: [
                  Image.asset(
                    'assets/images/ic_play_market.png',
                    width: 44,
                    height: 44,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFF33333E),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.shop,
                          color: Colors.white, size: 24),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    'Play market',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white : const Color(0xFF1E1E1E),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFFA22CC),
                        width: 2.2,
                      ),
                    ),
                    child: Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFFA22CC),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // 5. Gradient "Pay" Button
              TapBounce(
                onTap: () {
                  Navigator.of(ctx).pop();
                  onPaymentComplete();
                },
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFA22CC),
                        Color(0xFF936CE0),
                        Color(0xFF34ACEA),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFA22CC).withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Pay',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // 6. "Taxes/ Fees ⓘ" Footer
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Taxes/ Fees ',
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF8E8E93),
                    ),
                  ),
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: Color(0xFF8E8E93),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
