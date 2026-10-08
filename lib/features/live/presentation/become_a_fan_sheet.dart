import 'dart:io';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/injector.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../profile/data/profile_providers.dart';
import '../../profile/data/profile_repository.dart';
import '../../social/data/social_repository.dart';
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

class StarClipper extends CustomClipper<Path> {
  final int points;
  StarClipper({this.points = 5});

  @override
  Path getClip(Size size) {
    final path = Path();
    final halfWidth = size.width / 2;
    final halfHeight = size.height / 2;
    final radius = halfWidth;
    final innerRadius = radius * 0.48;
    final step = math.pi / points;
    var angle = -math.pi / 2;

    for (int i = 0; i < points * 2; i++) {
      final r = (i % 2 == 0) ? radius : innerRadius;
      final x = halfWidth + r * math.cos(angle);
      final y = halfHeight + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      angle += step;
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class StarBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final int points;

  StarBorderPainter({
    required this.color,
    required this.strokeWidth,
    this.points = 5,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    final halfWidth = size.width / 2;
    final halfHeight = size.height / 2;
    final radius = halfWidth;
    final innerRadius = radius * 0.48;
    final step = math.pi / points;
    var angle = -math.pi / 2;

    for (int i = 0; i < points * 2; i++) {
      final r = (i % 2 == 0) ? radius : innerRadius;
      final x = halfWidth + r * math.cos(angle);
      final y = halfHeight + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      angle += step;
    }
    path.close();

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant StarBorderPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.points != points;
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

  Widget _buildCreatorAvatarWidget(double size) {
    // 1. If backend hostAvatarFileId exists
    if (widget.room.hostAvatarFileId.isNotEmpty) {
      final avatarUrl = sl.isRegistered<SocialRepository>()
          ? sl<SocialRepository>().avatarUrl(widget.room.hostAvatarFileId)
          : '';
      if (avatarUrl.isNotEmpty) {
        return CachedNetworkImage(
          imageUrl: avatarUrl,
          fit: BoxFit.cover,
          width: size,
          height: size,
          placeholder: (_, _) => Container(color: const Color(0xFF2C2C36)),
          errorWidget: (_, _, _) => _fallbackCreatorImage(size),
        );
      }
    }

    // 2. Check avatarAsset if it is a legitimate avatar (not stream background)
    final rawAsset = widget.room.avatarAsset?.trim() ?? '';
    if (rawAsset.isNotEmpty &&
        !rawAsset.contains('explore_lake') &&
        !rawAsset.contains('explore_railway') &&
        !rawAsset.contains('live_onboard_bg')) {
      if (rawAsset.startsWith('http://') || rawAsset.startsWith('https://')) {
        return CachedNetworkImage(
          imageUrl: rawAsset,
          fit: BoxFit.cover,
          width: size,
          height: size,
          placeholder: (_, _) => Container(color: const Color(0xFF2C2C36)),
          errorWidget: (_, _, _) => _fallbackCreatorImage(size),
        );
      } else if (rawAsset.startsWith('/') ||
          rawAsset.contains(r':\') ||
          File(rawAsset).existsSync()) {
        return Image.file(
          File(rawAsset),
          fit: BoxFit.cover,
          width: size,
          height: size,
          errorBuilder: (_, _, _) => _fallbackCreatorImage(size),
        );
      } else {
        return Image.asset(
          rawAsset,
          fit: BoxFit.cover,
          width: size,
          height: size,
          errorBuilder: (_, _, _) => _fallbackCreatorImage(size),
        );
      }
    }

    return _fallbackCreatorImage(size);
  }

  Widget _fallbackCreatorImage(double size) {
    final name = widget.room.hostName.toLowerCase().trim();
    String asset = 'assets/images/live/live_host_01.jpg';
    if (name.contains('paul')) {
      asset = 'assets/images/live/avatar_paul.jpg';
    } else if (name.contains('diana') || name.contains('emma')) {
      asset = 'assets/images/live/avatar_diana.jpg';
    } else if (name.contains('liam')) {
      asset = 'assets/images/live/avatar_paul.jpg';
    } else if (name.contains('olivia') ||
        name.contains('alex') ||
        name.contains('mei')) {
      asset = 'assets/images/live/live_host_03.jpg';
    } else if (name.contains('noah') || name.contains('arjun')) {
      asset = 'assets/images/live/live_host_02.jpg';
    } else if (name.contains('zara') || name.contains('aisha')) {
      asset = 'assets/images/live/live_host_05.jpg';
    } else if (widget.room.avatarAsset != null &&
        widget.room.avatarAsset!.isNotEmpty &&
        !widget.room.avatarAsset!.contains('lake') &&
        !widget.room.avatarAsset!.contains('railway') &&
        !widget.room.avatarAsset!.contains('onboard')) {
      asset = widget.room.avatarAsset!;
    }

    return Image.asset(
      asset,
      fit: BoxFit.cover,
      width: size,
      height: size,
      errorBuilder: (_, _, _) => Container(
        width: size,
        height: size,
        color: const Color(0xFF2C2C36),
        alignment: Alignment.center,
        child: Text(
          widget.room.hostName.isNotEmpty
              ? widget.room.hostName[0].toUpperCase()
              : 'A',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: size * 0.36,
          ),
        ),
      ),
    );
  }

  Widget _buildUserAvatarWidget(double size) {
    final profile = ref.watch(myProfileProvider) ??
        (sl.isRegistered<ProfileRepository>()
            ? sl<ProfileRepository>().peekMine()
            : null);
    final rawAvatar = (profile?.data['avatarFileId'] as String?)?.trim() ?? '';
    const fallbackAsset = 'assets/images/koala_profile_cover.jpg';

    if (rawAvatar.isNotEmpty) {
      if (rawAvatar.startsWith('/') ||
          rawAvatar.contains(r':\') ||
          File(rawAvatar).existsSync()) {
        return Image.file(
          File(rawAvatar),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Image.asset(
            fallbackAsset,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        );
      } else if (rawAvatar == 'assets/images/koala_profile_cover.jpg' ||
          rawAvatar == 'koala' ||
          rawAvatar.startsWith('assets/')) {
        return Image.asset(
          fallbackAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
        );
      } else if (rawAvatar.startsWith('http://') ||
          rawAvatar.startsWith('https://')) {
        return CachedNetworkImage(
          imageUrl: rawAvatar,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, _) => Container(color: const Color(0xFF2E2C3A)),
          errorWidget: (_, _, _) => Image.asset(
            fallbackAsset,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        );
      } else {
        final avatarUrl = sl.isRegistered<SocialRepository>()
            ? sl<SocialRepository>().avatarUrl(rawAvatar)
            : '';
        if (avatarUrl.isNotEmpty) {
          return CachedNetworkImage(
            imageUrl: avatarUrl,
            width: size,
            height: size,
            fit: BoxFit.cover,
            placeholder: (_, _) => Container(color: const Color(0xFF2E2C3A)),
            errorWidget: (_, _, _) => Image.asset(
              fallbackAsset,
              width: size,
              height: size,
              fit: BoxFit.cover,
            ),
          );
        }
      }
    }

    return Image.asset(
      fallbackAsset,
      width: size,
      height: size,
      fit: BoxFit.cover,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;

    return Container(
      constraints: BoxConstraints(
        maxHeight: screenHeight * 0.90,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // Main bottom sheet container
          Container(
            margin: const EdgeInsets.only(top: 44),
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
            padding: EdgeInsets.fromLTRB(16, 50, 16, bottomInset + 14),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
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

                  const SizedBox(height: 16),

                  // Carousel of Plans (Smooth swipe responsive)
                  SizedBox(
                    height: 280,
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

                  const SizedBox(height: 16),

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

                  const SizedBox(height: 18),

                  // Dynamic Bottom Button: "★ Become a Fan" / "★ Become a Superfan" / "★ Become an Exclusive Fan"
                  TapBounce(
                    onTap: () {
                      widget.onBecomeFan(plans[_currentIndex]);
                    },
                    child: Container(
                      height: 52,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(26),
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
          ),

          // Overhanging Star Avatar Duo Badge (Front: Creator, Back: Current User)
          Positioned(
            top: 0,
            child: SizedBox(
              width: 126,
              height: 92,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // 1. Secondary star behind (Current User's Profile Picture)
                  Positioned(
                    right: 8,
                    top: 4,
                    child: Transform.rotate(
                      angle: 0.20,
                      child: CustomPaint(
                        size: const Size(66, 66),
                        painter: StarBorderPainter(
                          color: Colors.white,
                          strokeWidth: 2.8,
                        ),
                        child: ClipPath(
                          clipper: StarClipper(),
                          child: Container(
                            width: 66,
                            height: 66,
                            color: const Color(0xFF2E2C3A),
                            child: _buildUserAvatarWidget(66),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 2. Primary main star in front (Creator's Profile Picture)
                  Positioned(
                    left: 8,
                    top: 0,
                    child: CustomPaint(
                      size: const Size(86, 86),
                      painter: StarBorderPainter(
                        color: Colors.white,
                        strokeWidth: 3.5,
                      ),
                      child: ClipPath(
                        clipper: StarClipper(),
                        child: Container(
                          width: 86,
                          height: 86,
                          color: const Color(0xFF1E1E28),
                          child: _buildCreatorAvatarWidget(86),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            plan.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
              fontFamily: 'Roboto',
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: plan.perks.map((perk) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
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
          size: 20,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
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
