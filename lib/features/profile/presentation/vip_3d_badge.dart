import 'dart:math' as math;
import 'package:flutter/material.dart';

enum VipTierType {
  rookie(
    displayName: 'Rookie',
    assetPath: 'assets/images/vip_badge_rookie.png',
    glowColor: Color(0xFFC47B54),
  ),
  bronze(
    displayName: 'Bronze',
    assetPath: 'assets/images/vip_badge_bronze.png',
    glowColor: Color(0xFFCD7F32),
  ),
  silver(
    displayName: 'Silver',
    assetPath: 'assets/images/vip_badge_silver.png',
    glowColor: Color(0xFF93C5FD),
  ),
  royalGold(
    displayName: 'Royal Gold',
    assetPath: 'assets/images/vip_badge_royal_gold.png',
    glowColor: Color(0xFFF59E0B),
  ),
  imperialPlatinum(
    displayName: 'Imperial Platinum',
    assetPath: 'assets/images/vip_badge_imperial_platinum.png',
    glowColor: Color(0xFF38BDF8),
  ),
  diamond(
    displayName: 'Diamond',
    assetPath: 'assets/images/vip_badge_diamond.png',
    glowColor: Color(0xFFE11D48),
  ),
  amoraBlack(
    displayName: 'Amora Black',
    assetPath: 'assets/images/vip_badge_amora_black.png',
    glowColor: Color(0xFFA855F7),
  );

  final String displayName;
  final String assetPath;
  final Color glowColor;

  const VipTierType({
    required this.displayName,
    required this.assetPath,
    required this.glowColor,
  });

  static VipTierType fromName(String name) {
    final lower = name.toLowerCase().trim();
    if (lower.contains('rookie')) return VipTierType.rookie;
    if (lower.contains('bronze')) return VipTierType.bronze;
    if (lower.contains('silver')) return VipTierType.silver;
    if (lower.contains('royal') || lower.contains('gold')) {
      return VipTierType.royalGold;
    }
    if (lower.contains('imperial') || lower.contains('platinum')) {
      return VipTierType.imperialPlatinum;
    }
    if (lower.contains('diamond')) return VipTierType.diamond;
    if (lower.contains('black') || lower.contains('amora')) {
      return VipTierType.amoraBlack;
    }
    return VipTierType.rookie;
  }
}

class Vip3DBadge extends StatefulWidget {
  final String tierName;
  final bool isActive;
  final double size;

  const Vip3DBadge({
    super.key,
    required this.tierName,
    required this.isActive,
    this.size = 122.0,
  });

  @override
  State<Vip3DBadge> createState() => _Vip3DBadgeState();
}

class _Vip3DBadgeState extends State<Vip3DBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _pulse = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
    if (widget.isActive) _ctrl.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(Vip3DBadge old) {
    super.didUpdateWidget(old);
    if (widget.isActive != old.isActive) {
      if (widget.isActive) {
        _ctrl.repeat(reverse: true);
      } else {
        _ctrl.stop();
        _ctrl.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tier = VipTierType.fromName(widget.tierName);

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final double floatY = widget.isActive ? (-2.5 * _pulse.value) : 0.0;

        return Transform.translate(
          offset: Offset(0, floatY),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // 1. Pure 3D badge emblem
                Image.asset(
                  tier.assetPath,
                  width: widget.size,
                  height: widget.size,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (context, error, stackTrace) => Center(
                    child: Icon(
                      Icons.military_tech_rounded,
                      size: widget.size * 0.6,
                      color: tier.glowColor,
                    ),
                  ),
                ),

                // 2. Specular metallic gleam flare sweep when active (shiny light beam)
                if (widget.isActive)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ShaderMask(
                        shaderCallback: (bounds) {
                          final double start = -1.2 + (_pulse.value * 2.6);
                          return LinearGradient(
                            begin: Alignment(start - 0.5, -1.0),
                            end: Alignment(start + 0.5, 1.0),
                            colors: [
                              Colors.transparent,
                              Colors.white.withValues(alpha: 0.15),
                              Colors.white.withValues(alpha: 0.70),
                              Colors.white.withValues(alpha: 0.15),
                              Colors.transparent,
                            ],
                            stops: const [0.0, 0.40, 0.50, 0.60, 1.0],
                          ).createShader(bounds);
                        },
                        blendMode: BlendMode.srcATop,
                        child: Image.asset(
                          tier.assetPath,
                          width: widget.size,
                          height: widget.size,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),

                // 3. Shimmering star sparkle glints at peak highlights
                if (widget.isActive)
                  Positioned(
                    top: widget.size * 0.04,
                    right: widget.size * 0.16,
                    child: IgnorePointer(
                      child: _SparkleGlint(
                        size: widget.size * 0.26,
                        progress: _pulse.value,
                      ),
                    ),
                  ),
                if (widget.isActive)
                  Positioned(
                    bottom: widget.size * 0.08,
                    left: widget.size * 0.20,
                    child: IgnorePointer(
                      child: _SparkleGlint(
                        size: widget.size * 0.20,
                        progress: (1.0 - _pulse.value),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SPECULAR JEWEL SPARKLE GLINT
// ─────────────────────────────────────────────────────────────────────────────
class _SparkleGlint extends StatelessWidget {
  final double size;
  final double progress;

  const _SparkleGlint({
    required this.size,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _SparklePainter(progress: progress),
    );
  }
}

class _SparklePainter extends CustomPainter {
  final double progress;

  _SparklePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2;

    // Smooth flare pulsing
    final double opacity = (math.sin(progress * math.pi)).clamp(0.0, 1.0);
    if (opacity <= 0.02) return;

    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity * 0.95)
      ..style = PaintingStyle.fill;

    // Vertical beam
    final pathV = Path()
      ..moveTo(cx, cy - r)
      ..quadraticBezierTo(cx, cy, cx + r * 0.18, cy)
      ..quadraticBezierTo(cx, cy, cx, cy + r)
      ..quadraticBezierTo(cx, cy, cx - r * 0.18, cy)
      ..quadraticBezierTo(cx, cy, cx, cy - r)
      ..close();
    canvas.drawPath(pathV, paint);

    // Horizontal beam
    final pathH = Path()
      ..moveTo(cx - r, cy)
      ..quadraticBezierTo(cx, cy, cx, cy - r * 0.18)
      ..quadraticBezierTo(cx, cy, cx + r, cy)
      ..quadraticBezierTo(cx, cy, cx, cy + r * 0.18)
      ..quadraticBezierTo(cx, cy, cx - r, cy)
      ..close();
    canvas.drawPath(pathH, paint);

    // Central bright flare core
    canvas.drawCircle(
      Offset(cx, cy),
      r * 0.24,
      Paint()..color = Colors.white.withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(covariant _SparklePainter old) => old.progress != progress;
}
