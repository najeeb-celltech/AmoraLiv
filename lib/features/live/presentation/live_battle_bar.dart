import 'dart:io';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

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
  final List<_FirecrackerSpark> _sparks = [];
  final List<_FirecrackerFlash> _flashes = [];
  final math.Random _random = math.Random();
  final Stopwatch _clock = Stopwatch();
  double _lastElapsedMs = 0.0;
  double _nextBurstInMs = 0.0;
  double _lastSplitX = 0.0;

  static const int _maxSparks = 85;

  @override
  void initState() {
    super.initState();
    _clock.start();
    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..addListener(_onSparkleTick)
     ..repeat();
  }

  void _onSparkleTick() {
    // Frame-rate independent step (1.0 == one 60fps frame).
    final nowMs = _clock.elapsedMicroseconds / 1000.0;
    final deltaMs = (nowMs - _lastElapsedMs).clamp(0.0, 50.0);
    _lastElapsedMs = nowMs;
    final dt = deltaMs / (1000.0 / 60.0);

    // 1. Advance existing sparks (drag + gravity) and flashes
    for (final s in _sparks) {
      s.update(dt);
    }
    _sparks.removeWhere((s) => s.life <= 0.0);
    for (final f in _flashes) {
      f.life -= 0.12 * dt;
    }
    _flashes.removeWhere((f) => f.life <= 0.0);

    // 2. Non-stop firecracker bursts at the meeting seam
    if (_lastSplitX > 0.0) {
      _nextBurstInMs -= deltaMs;
      if (_nextBurstInMs <= 0.0) {
        _spawnBurst();
        // Continuous non-stop rapid crackling: constant stream of bursts
        _nextBurstInMs = 30.0 + _random.nextDouble() * 40.0;
      }
    }
  }

  void _spawnBurst() {
    while (_sparks.length >= _maxSparks) {
      _sparks.removeAt(0);
    }
    final originX = _lastSplitX + (_random.nextDouble() * 5.0 - 2.5);
    final originY = 2.5 + (_random.nextDouble() * 3.0 - 1.5);

    final palette = [
      Colors.white,
      const Color(0xFFFFF3B0), // hot white-gold
      const Color(0xFFFFD54F), // amber
      const Color(0xFFFF9F43), // firecracker orange
      const Color(0xFFFF5E3A), // ember red
      widget.leftColor,        // pink side
      widget.rightColor,       // blue side
    ];

    if (_flashes.length < 4 && _random.nextDouble() < 0.7) {
      _flashes.add(_FirecrackerFlash(originX, originY));
    }

    final count = 4 + _random.nextInt(4);
    for (var i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2 +
          (_random.nextDouble() * 0.8 - 0.4);
      final speed = 0.6 + _random.nextDouble() * 1.05;
      _sparks.add(
        _FirecrackerSpark(
          x: originX,
          y: originY,
          vx: math.cos(angle) * speed * 1.35,
          vy: math.sin(angle) * speed * 0.9,
          size: 0.9 + _random.nextDouble() * 0.9,
          decay: 0.022 + _random.nextDouble() * 0.022,
          color: palette[_random.nextInt(palette.length)],
          flickerSeed: _random.nextDouble() * math.pi * 2,
        ),
      );
    }
  }

  @override
  void dispose() {
    _sparkleController.removeListener(_onSparkleTick);
    _sparkleController.dispose();
    _clock.stop();
    _sparks.clear();
    _flashes.clear();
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
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _FirecrackerPainter(
                              sparks: _sparks,
                              flashes: _flashes,
                            ),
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

/// A single firecracker spark shot out from the battle seam.
class _FirecrackerSpark {
  double x;
  double y;
  double vx;
  double vy;
  final double size;
  final double decay;
  final Color color;
  final double flickerSeed;
  double life = 1.0;
  double prevX;
  double prevY;

  _FirecrackerSpark({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.decay,
    required this.color,
    required this.flickerSeed,
  })  : prevX = x,
        prevY = y;

  void update(double dt) {
    prevX = x;
    prevY = y;
    final drag = math.pow(0.93, dt).toDouble();
    vx *= drag;
    vy = vy * drag + 0.035 * dt; // light gravity so sparks droop
    x += vx * dt;
    y += vy * dt;
    life -= decay * dt;
  }
}

/// Short bright pop at the burst origin.
class _FirecrackerFlash {
  final double x;
  final double y;
  double life = 1.0;

  _FirecrackerFlash(this.x, this.y);
}

class _FirecrackerPainter extends CustomPainter {
  final List<_FirecrackerSpark> sparks;
  final List<_FirecrackerFlash> flashes;

  _FirecrackerPainter({required this.sparks, required this.flashes});

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Pop flashes
    for (final f in flashes) {
      final t = f.life.clamp(0.0, 1.0);
      final radius = 2.0 + (1.0 - t) * 5.0;
      final glow = Paint()
        ..color = const Color(0xFFFFE9A8).withValues(alpha: 0.55 * t)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
      canvas.drawCircle(Offset(f.x, f.y), radius, glow);
      final core = Paint()..color = Colors.white.withValues(alpha: 0.9 * t);
      canvas.drawCircle(Offset(f.x, f.y), 1.4 * t + 0.4, core);
    }

    // 2. Spark trails + glowing heads
    for (final s in sparks) {
      final t = s.life.clamp(0.0, 1.0);
      if (t <= 0.0) continue;
      // Crackle flicker as the spark burns out
      final flicker = t < 0.45
          ? (0.55 + 0.45 * math.sin(s.flickerSeed + (1.0 - t) * 60.0).abs())
          : 1.0;
      final alpha = (t * flicker).clamp(0.0, 1.0);

      final head = Offset(s.x, s.y);
      final tail = Offset(
        s.x - (s.x - s.prevX) * 3.2 - s.vx * 1.6,
        s.y - (s.y - s.prevY) * 3.2 - s.vy * 1.6,
      );

      final trail = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s.size * (0.6 + 0.4 * t)
        ..shader = LinearGradient(
          colors: [
            s.color.withValues(alpha: 0.0),
            s.color.withValues(alpha: alpha),
          ],
        ).createShader(Rect.fromPoints(tail, head).inflate(0.5));
      canvas.drawLine(tail, head, trail);

      final glow = Paint()
        ..color = s.color.withValues(alpha: 0.5 * alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6);
      canvas.drawCircle(head, s.size * 1.3, glow);

      final core = Paint()
        ..color = Color.lerp(s.color, Colors.white, 0.6)!
            .withValues(alpha: alpha);
      canvas.drawCircle(head, s.size * 0.55, core);
    }
  }

  @override
  bool shouldRepaint(covariant _FirecrackerPainter oldDelegate) => true;
}
