import 'dart:io';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_glitter_effect/flutter_glitter_effect.dart';

import '../../../core/widgets/tap_bounce.dart';

/// Top PK / Live Battle bar matching reference design:
/// - Left: Creator avatar with coin + score underneath
/// - Right: Stacked creator & contributor avatars with coin + score underneath
/// - Middle: Tug-of-war battle progress bar in app colors (Pink for left, Blue for right)
///   Dynamically expands pink when left creator is winning, and blue when right creator is winning.
/// - Tapping any avatar navigates to their profile page.
class LiveBattleBar extends StatelessWidget {
  final String leftUserId;
  final String leftDisplayName;
  final String? leftAvatarUrl;
  final int leftScore;

  final String rightUserId;
  final String rightDisplayName;
  final String? rightAvatarUrl;
  final int rightScore;

  final String? contributorUserId;
  final String? contributorDisplayName;
  final String? contributorAvatarUrl;

  final String? battleTime;

  final void Function({
    required String userId,
    required String name,
    String? avatar,
  })? onOpenProfile;

  const LiveBattleBar({
    super.key,
    required this.leftUserId,
    required this.leftDisplayName,
    this.leftAvatarUrl,
    required this.leftScore,
    required this.rightUserId,
    required this.rightDisplayName,
    this.rightAvatarUrl,
    required this.rightScore,
    this.contributorUserId,
    this.contributorDisplayName,
    this.contributorAvatarUrl,
    this.battleTime,
    this.onOpenProfile,
  });

  static const Color pinkSide = Color(0xFFFA22CC);
  static const Color blueSide = Color(0xFF34ACEA);

  @override
  Widget build(BuildContext context) {
    final timeStr = (battleTime != null && battleTime!.isNotEmpty)
        ? battleTime!
        : '05:00';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Creator
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BattleAvatar(
                size: 40,
                avatarUrl: leftAvatarUrl,
                onTap: () {
                  onOpenProfile?.call(
                    userId: leftUserId,
                    name: leftDisplayName,
                    avatar: leftAvatarUrl,
                  );
                },
              ),
              const SizedBox(height: 5),
              _CoinScore(score: leftScore),
            ],
          ),

          // Horizontal Battle Progress Line with Battle Time just above it
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _BattleTimePill(time: timeStr),
                  const SizedBox(height: 5),
                  _BattleLine(
                    leftScore: leftScore,
                    rightScore: rightScore,
                    leftColor: pinkSide,
                    rightColor: blueSide,
                  ),
                ],
              ),
            ),
          ),

          // Right Creator & Contributor
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                width: 54,
                height: 40,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Rear Contributor Avatar
                    Positioned(
                      right: 0,
                      top: 3,
                      child: _BattleAvatar(
                        size: 34,
                        avatarUrl: contributorAvatarUrl ??
                            'assets/images/live/live_host_05.jpg',
                        onTap: () {
                          onOpenProfile?.call(
                            userId: contributorUserId ?? 'contributor_01',
                            name: contributorDisplayName ?? 'Supporter',
                            avatar: contributorAvatarUrl ??
                                'assets/images/live/live_host_05.jpg',
                          );
                        },
                      ),
                    ),
                    // Front Opponent Creator Avatar
                    Positioned(
                      left: 0,
                      top: 0,
                      child: _BattleAvatar(
                        size: 40,
                        avatarUrl: rightAvatarUrl ??
                            'assets/images/live/battle_opponent_sample.jpg',
                        onTap: () {
                          onOpenProfile?.call(
                            userId: rightUserId,
                            name: rightDisplayName,
                            avatar: rightAvatarUrl ??
                                'assets/images/live/battle_opponent_sample.jpg',
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              _CoinScore(score: rightScore),
            ],
          ),
        ],
      ),
    );
  }
}

class _BattleAvatar extends StatelessWidget {
  final double size;
  final String? avatarUrl;
  final VoidCallback onTap;

  const _BattleAvatar({
    required this.size,
    this.avatarUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TapBounce(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black38,
              blurRadius: 4,
              offset: Offset(0, 1.5),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: _buildImage(),
      ),
    );
  }

  Widget _buildImage() {
    final url = avatarUrl?.trim() ?? '';
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => _fallback(),
      );
    } else if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(),
      );
    } else if (url.isNotEmpty &&
        (url.startsWith('/') || url.contains(r':\') || File(url).existsSync())) {
      return Image.file(
        File(url),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }
    return _fallback();
  }

  Widget _fallback() {
    return Image.asset(
      'assets/images/live/live_host_01.jpg',
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        color: const Color(0xFF1E1A29),
        alignment: Alignment.center,
        child: const Icon(
          Icons.person_rounded,
          color: Colors.white70,
          size: 20,
        ),
      ),
    );
  }
}

class _BattleTimePill extends StatelessWidget {
  final String time;

  const _BattleTimePill({required this.time});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.access_time_rounded,
            size: 11.5,
            color: Colors.white,
            shadows: [
              Shadow(color: Colors.black26, blurRadius: 2),
            ],
          ),
          const SizedBox(width: 3.5),
          Text(
            time,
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
    );
  }
}

class _CoinScore extends StatelessWidget {
  final int score;

  const _CoinScore({required this.score});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Gold Coin Icon matching homepage header
        Container(
          width: 15,
          height: 15,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFFFC700),
          ),
          child: Center(
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFE6A800),
                  width: 1.0,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          '$score',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFamily: 'Roboto',
            letterSpacing: 0.2,
            height: 1.1,
            shadows: [
              Shadow(
                color: Colors.black54,
                blurRadius: 3,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BattleLine extends StatefulWidget {
  final int leftScore;
  final int rightScore;
  final Color leftColor;
  final Color rightColor;

  const _BattleLine({
    required this.leftScore,
    required this.rightScore,
    required this.leftColor,
    required this.rightColor,
  });

  @override
  State<_BattleLine> createState() => _BattleLineState();
}

class _BattleLineState extends State<_BattleLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sparkleController;
  final List<Glitter> _glitters = [];
  final math.Random _random = math.Random();
  double _lastSplitX = 0.0;
  double _lastRatio = 0.5;
  int _tickCount = 0;

  @override
  void initState() {
    super.initState();
    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..addListener(_onSparkleTick)
     ..repeat();
  }

  void _onSparkleTick() {
    // 1. Advance existing particles
    for (final g in _glitters) {
      g.update(false);
    }
    _glitters.removeWhere((g) => g.size <= 0.2);

    // 2. Spawn glitter particles around the meeting seam if both sides are active
    if (_lastRatio > 0.0 && _lastRatio < 1.0 && _lastSplitX > 0.0) {
      _tickCount++;
      if (_tickCount % 4 == 0 && _glitters.length < 14) {
        final seamColors = [
          Colors.white,
          Colors.white.withValues(alpha: 0.9),
          const Color(0xFFFFF9C4), // pale gold shimmer
          const Color(0xFFFFD54F), // amber shimmer
          widget.leftColor,        // pink side
          widget.rightColor,       // cyan side
        ];
        _glitters.add(
          Glitter(
            _lastSplitX + (_random.nextDouble() * 6.0 - 3.0),
            2.5 + (_random.nextDouble() * 4.0 - 2.0),
            _random,
            1.8,
            seamColors,
            false,
            2.0,
          ),
        );
      }
    } else {
      _glitters.clear();
    }
  }

  @override
  void dispose() {
    _sparkleController.removeListener(_onSparkleTick);
    _sparkleController.dispose();
    _glitters.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Dynamic ratio: 1.0 = 100% pink, 0.0 = 100% blue, 0.5 = 50/50 tie
    final double targetRatio;
    if (widget.leftScore == 0 && widget.rightScore == 0) {
      targetRatio = 0.5;
    } else if (widget.leftScore > 0 && widget.rightScore == 0) {
      targetRatio = 1.0;
    } else if (widget.leftScore == 0 && widget.rightScore > 0) {
      targetRatio = 0.0;
    } else {
      targetRatio =
          (widget.leftScore / (widget.leftScore + widget.rightScore)).clamp(0.06, 0.94);
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: targetRatio, end: targetRatio),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      builder: (context, ratio, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final totalWidth = constraints.maxWidth;
            final splitX = (totalWidth * ratio).clamp(0.0, totalWidth);
            _lastSplitX = splitX;
            _lastRatio = ratio;

            return RepaintBoundary(
              child: AnimatedBuilder(
                animation: _sparkleController,
                builder: (context, _) {
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        height: 5.0,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(2.5),
                          boxShadow: [
                            BoxShadow(
                              color: ratio >= 0.5
                                  ? widget.leftColor.withValues(alpha: 0.45)
                                  : widget.rightColor.withValues(alpha: 0.45),
                              blurRadius: 5,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: CustomPaint(
                          size: const Size(double.infinity, 5.0),
                          painter: _BattleBarPainter(
                            ratio: ratio,
                            leftColor: widget.leftColor,
                            rightColor: widget.rightColor,
                          ),
                        ),
                      ),
                      if (ratio > 0.0 && ratio < 1.0)
                        Positioned.fill(
                          child: CustomPaint(
                            painter: GlitterPainter(
                              _glitters,
                              ParticleShape.circle,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}

class _BattleBarPainter extends CustomPainter {
  final double ratio; // 0.0 (all blue) to 1.0 (all pink)
  final Color leftColor;
  final Color rightColor;

  _BattleBarPainter({
    required this.ratio,
    required this.leftColor,
    required this.rightColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = size.width;
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, w, h),
      Radius.circular(h / 2),
    );

    canvas.save();
    canvas.clipRRect(r);

    // Background track
    final bgPaint = Paint()..color = const Color(0x33000000);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    final splitX = (w * ratio).clamp(0.0, w);
    const slant = 2.5;

    // Pink Side (Left)
    if (ratio > 0.0) {
      final leftPath = Path()
        ..moveTo(0, 0)
        ..lineTo((splitX + slant).clamp(0.0, w), 0)
        ..lineTo((splitX - slant).clamp(0.0, w), h)
        ..lineTo(0, h)
        ..close();
      final leftPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            leftColor,
            Color.lerp(leftColor, Colors.white, 0.12)!,
          ],
        ).createShader(Rect.fromLTWH(0, 0, splitX, h));
      canvas.drawPath(leftPath, leftPaint);
    }

    // Blue Side (Right)
    if (ratio < 1.0) {
      final rightPath = Path()
        ..moveTo((splitX + slant).clamp(0.0, w), 0)
        ..lineTo(w, 0)
        ..lineTo(w, h)
        ..lineTo((splitX - slant).clamp(0.0, w), h)
        ..close();
      final rightPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(rightColor, Colors.white, 0.12)!,
            rightColor,
          ],
        ).createShader(Rect.fromLTWH(splitX, 0, w - splitX, h));
      canvas.drawPath(rightPath, rightPaint);
    }

    // Center collision seam divider
    if (ratio > 0.0 && ratio < 1.0) {
      final seamPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.95)
        ..strokeWidth = 1.2
        ..style = PaintingStyle.stroke;
      canvas.drawLine(
        Offset((splitX + slant).clamp(0.0, w), 0),
        Offset((splitX - slant).clamp(0.0, w), h),
        seamPaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BattleBarPainter oldDelegate) {
    return oldDelegate.ratio != ratio ||
        oldDelegate.leftColor != leftColor ||
        oldDelegate.rightColor != rightColor;
  }
}
