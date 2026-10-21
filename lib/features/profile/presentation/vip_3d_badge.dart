import 'dart:math' as math;
import 'package:flutter/material.dart';

enum VipTierType {
  rookie,
  bronze,
  silver,
  gold,
  platinum,
  diamond,
  amoraBlack;

  static VipTierType fromName(String name) {
    final lower = name.toLowerCase().trim();
    if (lower.contains('rookie')) return VipTierType.rookie;
    if (lower.contains('bronze')) return VipTierType.bronze;
    if (lower.contains('silver')) return VipTierType.silver;
    if (lower.contains('gold')) return VipTierType.gold;
    if (lower.contains('platinum')) return VipTierType.platinum;
    if (lower.contains('diamond')) return VipTierType.diamond;
    if (lower.contains('black')) return VipTierType.amoraBlack;
    return VipTierType.rookie;
  }
}

class VipTierTheme {
  final List<Color> rimColors;
  final List<Color> innerColors;
  final Color bevelHighlight;
  final Color bevelShadow;
  final Color glowColor;
  final Color accentColor;

  const VipTierTheme({
    required this.rimColors,
    required this.innerColors,
    required this.bevelHighlight,
    required this.bevelShadow,
    required this.glowColor,
    required this.accentColor,
  });

  static VipTierTheme of(VipTierType type) {
    switch (type) {
      case VipTierType.rookie:
        return const VipTierTheme(
          rimColors: [
            Color(0xFFF1F5F9),
            Color(0xFF94A3B8),
            Color(0xFF475569),
            Color(0xFF1E293B),
            Color(0xFF64748B),
            Color(0xFFCBD5E1),
          ],
          innerColors: [
            Color(0xFF334155),
            Color(0xFF1E293B),
            Color(0xFF0F172A),
          ],
          bevelHighlight: Color(0xFFF8FAFC),
          bevelShadow: Color(0xFF0A0F1D),
          glowColor: Color(0xFF64748B),
          accentColor: Color(0xFF94A3B8),
        );
      case VipTierType.bronze:
        return const VipTierTheme(
          rimColors: [
            Color(0xFFFFEDD5),
            Color(0xFFF97316),
            Color(0xFFC2410C),
            Color(0xFF7C2D12),
            Color(0xFFEA580C),
            Color(0xFFFED7AA),
          ],
          innerColors: [
            Color(0xFF7C2D12),
            Color(0xFF431407),
            Color(0xFF1C0803),
          ],
          bevelHighlight: Color(0xFFFFF7ED),
          bevelShadow: Color(0xFF280B04),
          glowColor: Color(0xFFC2410C),
          accentColor: Color(0xFFFB923C),
        );
      case VipTierType.silver:
        return const VipTierTheme(
          rimColors: [
            Color(0xFFFFFFFF),
            Color(0xFFE2E8F0),
            Color(0xFF94A3B8),
            Color(0xFF475569),
            Color(0xFFCBD5E1),
            Color(0xFFFFFFFF),
          ],
          innerColors: [
            Color(0xFF64748B),
            Color(0xFF334155),
            Color(0xFF1E293B),
          ],
          bevelHighlight: Color(0xFFFFFFFF),
          bevelShadow: Color(0xFF0F172A),
          glowColor: Color(0xFFA0AEC0),
          accentColor: Color(0xFFE2E8F0),
        );
      case VipTierType.gold:
        return const VipTierTheme(
          rimColors: [
            Color(0xFFFFFBEB),
            Color(0xFFFDE047),
            Color(0xFFEAB308),
            Color(0xFFA16207),
            Color(0xFFCA8A04),
            Color(0xFFFEF08A),
          ],
          innerColors: [
            Color(0xFFB45309),
            Color(0xFF78350F),
            Color(0xFF451A03),
          ],
          bevelHighlight: Color(0xFFFEF9C3),
          bevelShadow: Color(0xFF321302),
          glowColor: Color(0xFFF59E0B),
          accentColor: Color(0xFFFBBF24),
        );
      case VipTierType.platinum:
        return const VipTierTheme(
          rimColors: [
            Color(0xFFFFFFFF),
            Color(0xFFE0F2FE),
            Color(0xFF7DD3FC),
            Color(0xFF0284C7),
            Color(0xFF38BDF8),
            Color(0xFFF0F9FF),
          ],
          innerColors: [
            Color(0xFF0C4A6E),
            Color(0xFF075985),
            Color(0xFF082F49),
          ],
          bevelHighlight: Color(0xFFFFFFFF),
          bevelShadow: Color(0xFF031926),
          glowColor: Color(0xFF38BDF8),
          accentColor: Color(0xFF7DD3FC),
        );
      case VipTierType.diamond:
        return const VipTierTheme(
          rimColors: [
            Color(0xFFFFFFFF),
            Color(0xFFCFF8FF),
            Color(0xFF38BDF8),
            Color(0xFF0284C7),
            Color(0xFFBAE6FD),
            Color(0xFFFFFFFF),
          ],
          innerColors: [
            Color(0xFF0369A1),
            Color(0xFF075985),
            Color(0xFF082F49),
          ],
          bevelHighlight: Color(0xFFFFFFFF),
          bevelShadow: Color(0xFF021E2F),
          glowColor: Color(0xFF00E5FF),
          accentColor: Color(0xFF38BDF8),
        );
      case VipTierType.amoraBlack:
        return const VipTierTheme(
          rimColors: [
            Color(0xFFFFFBEB),
            Color(0xFFFBBF24),
            Color(0xFFB45309),
            Color(0xFF78350F),
            Color(0xFFFDE68A),
            Color(0xFFFFFFFF),
          ],
          innerColors: [
            Color(0xFF18181B),
            Color(0xFF09090B),
            Color(0xFF000000),
          ],
          bevelHighlight: Color(0xFFFEF3C7),
          bevelShadow: Color(0xFF000000),
          glowColor: Color(0xFFFA22CC),
          accentColor: Color(0xFFFA22CC),
        );
    }
  }
}

/// A high-standard 3D Heraldic VIP Badge with true dimensional bevels,
/// metallic reflections, glossy curved sheen, and tier-specific 3D sculptures.
class Vip3DBadge extends StatefulWidget {
  final String tierName;
  final bool isActive;
  final double size;

  const Vip3DBadge({
    super.key,
    required this.tierName,
    required this.isActive,
    this.size = 80.0,
  });

  @override
  State<Vip3DBadge> createState() => _Vip3DBadgeState();
}

class _Vip3DBadgeState extends State<Vip3DBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    if (widget.isActive) {
      _animController.repeat();
    }
  }

  @override
  void didUpdateWidget(Vip3DBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive != oldWidget.isActive) {
      if (widget.isActive) {
        _animController.repeat();
      } else {
        _animController.stop();
        _animController.value = 0.0;
      }
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = VipTierType.fromName(widget.tierName);
    final theme = VipTierTheme.of(type);

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, _) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _Vip3DBadgePainter(
            type: type,
            theme: theme,
            isActive: widget.isActive,
            gleamProgress: widget.isActive ? _animController.value : 0.0,
          ),
        );
      },
    );
  }
}

class _Vip3DBadgePainter extends CustomPainter {
  final VipTierType type;
  final VipTierTheme theme;
  final bool isActive;
  final double gleamProgress;

  _Vip3DBadgePainter({
    required this.type,
    required this.theme,
    required this.isActive,
    required this.gleamProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final padding = isActive ? 5.0 : 3.0;
    final rect = Rect.fromLTWH(
      padding,
      padding,
      size.width - padding * 2,
      size.height - padding * 2,
    );

    // 1. Ambient Volumetric Glow & Drop Shadow
    _drawVolumetricShadow(canvas, rect);

    // 2. Outer Beveled Metallic Shield Rim
    final outerPath = _getShieldPath(rect);
    final rimInset = rect.width * 0.085;
    final innerPath = _getInsetShieldPath(rect, rimInset);

    final rimPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: theme.rimColors,
        stops: const [0.0, 0.22, 0.48, 0.72, 0.88, 1.0],
      ).createShader(rect);
    canvas.drawPath(outerPath, rimPaint);

    // 3. 3D Light & Shadow Ridge Strokes on Outer Rim
    _drawRimBevelHighlights(canvas, outerPath, innerPath, rect);

    // 4. Inner Shield Plate (Recessed Deep Core)
    final platePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.25, -0.35),
        radius: 0.95,
        colors: theme.innerColors,
      ).createShader(rect);
    canvas.drawPath(innerPath, platePaint);

    // Inner rim shadow groove (creates recessed depth)
    final groovePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.black.withValues(alpha: 0.45);
    canvas.drawPath(innerPath, groovePaint);

    // 5. Specular Gloss Curve (Reflective 3D Glass Arc)
    _drawGlassSheen(canvas, innerPath, rect);

    // 6. Tier-Specific 3D Sculpted Emblem
    _drawEmblem(canvas, rect);

    // 7. Dynamic Metallic Gleam Sweep (when active)
    if (isActive && gleamProgress > 0) {
      _drawGleamSweep(canvas, outerPath, rect);
    }

    // 8. Sparkle Flares
    _drawSparkles(canvas, rect);
  }

  void _drawVolumetricShadow(Canvas canvas, Rect rect) {
    // Black shadow behind badges removed as requested
  }

  void _drawRimBevelHighlights(
      Canvas canvas, Path outerPath, Path innerPath, Rect rect) {
    // Top-Left Light Highlight Edge
    final highlightPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          theme.bevelHighlight.withValues(alpha: 0.95),
          theme.bevelHighlight.withValues(alpha: 0.4),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 0.8],
      ).createShader(rect);
    canvas.drawPath(outerPath, highlightPaint);

    // Bottom-Right Ambient Occlusion Shadow Edge
    final shadowEdgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.transparent,
          theme.bevelShadow.withValues(alpha: 0.5),
          theme.bevelShadow.withValues(alpha: 0.95),
        ],
        stops: const [0.3, 0.65, 1.0],
      ).createShader(rect);
    canvas.drawPath(outerPath, shadowEdgePaint);
  }

  void _drawGlassSheen(Canvas canvas, Path innerPath, Rect rect) {
    canvas.save();
    canvas.clipPath(innerPath);

    final w = rect.width;
    final h = rect.height;
    final x = rect.left;
    final y = rect.top;

    final sheenPath = Path()
      ..moveTo(x + w * 0.05, y + h * 0.12)
      ..quadraticBezierTo(x + w * 0.25, y + h * 0.02, x + w * 0.5, y)
      ..quadraticBezierTo(x + w * 0.75, y + h * 0.02, x + w * 0.95, y + h * 0.12)
      ..lineTo(x + w * 0.96, y + h * 0.36)
      ..cubicTo(
        x + w * 0.68,
        y + h * 0.56,
        x + w * 0.28,
        y + h * 0.52,
        x + w * 0.04,
        y + h * 0.32,
      )
      ..close();

    final sheenPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.36),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(rect);

    canvas.drawPath(sheenPath, sheenPaint);
    canvas.restore();
  }

  void _drawEmblem(Canvas canvas, Rect rect) {
    final cx = rect.center.dx;
    final cy = rect.center.dy + rect.height * 0.02;

    switch (type) {
      case VipTierType.rookie:
        _drawRookieEmblem(canvas, cx, cy, rect.width * 0.52);
        break;
      case VipTierType.bronze:
        _drawBronzeEmblem(canvas, cx, cy, rect.width * 0.54);
        break;
      case VipTierType.silver:
        _drawSilverEmblem(canvas, cx, cy, rect.width * 0.56);
        break;
      case VipTierType.gold:
        _drawGoldCrownEmblem(canvas, cx, cy, rect.width * 0.60);
        break;
      case VipTierType.platinum:
        _drawPlatinumEmblem(canvas, cx, cy, rect.width * 0.60);
        break;
      case VipTierType.diamond:
        _drawDiamondGemEmblem(canvas, cx, cy, rect.width * 0.58);
        break;
      case VipTierType.amoraBlack:
        _drawAmoraBlackEmblem(canvas, cx, cy, rect.width * 0.62);
        break;
    }
  }

  // ─── 1. Rookie: 3D Steel Star with Winged Chevrons ────────────────────────
  void _drawRookieEmblem(Canvas canvas, double cx, double cy, double size) {
    final r = size * 0.44;
    _draw3DChiseledStar(
      canvas,
      cx,
      cy - size * 0.06,
      r,
      r * 0.45,
      litColor: const Color(0xFFF8FAFC),
      midColor: const Color(0xFFCBD5E1),
      shadowColor: const Color(0xFF475569),
    );

    // Dual Winged Chevrons below the star
    final p = Path();
    final yChe = cy + size * 0.30;
    p.moveTo(cx - size * 0.35, yChe - size * 0.08);
    p.lineTo(cx, yChe + size * 0.08);
    p.lineTo(cx + size * 0.35, yChe - size * 0.08);
    p.lineTo(cx + size * 0.28, yChe - size * 0.16);
    p.lineTo(cx, yChe);
    p.lineTo(cx - size * 0.28, yChe - size * 0.16);
    p.close();

    final chevronPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFE2E8F0), Color(0xFF94A3B8), Color(0xFF334155)],
      ).createShader(Rect.fromCircle(center: Offset(cx, yChe), radius: size * 0.35));
    canvas.drawPath(p, chevronPaint);
  }

  // ─── 2. Bronze: 3D Roman Star with Laurel Wreath ──────────────────────────
  void _drawBronzeEmblem(Canvas canvas, double cx, double cy, double size) {
    // Sculpted Laurel Wreath Arcs
    final laurelPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.4
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFEDD5), Color(0xFFF97316), Color(0xFF7C2D12)],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: size * 0.45));

    final leftLaurel = Path()
      ..arcTo(
        Rect.fromCircle(center: Offset(cx, cy + size * 0.04), radius: size * 0.42),
        math.pi * 0.45,
        math.pi * 0.85,
        false,
      );
    final rightLaurel = Path()
      ..arcTo(
        Rect.fromCircle(center: Offset(cx, cy + size * 0.04), radius: size * 0.42),
        math.pi * 0.55,
        -math.pi * 0.85,
        false,
      );
    canvas.drawPath(leftLaurel, laurelPaint);
    canvas.drawPath(rightLaurel, laurelPaint);

    // Central 3D Bronze Star
    final r = size * 0.40;
    _draw3DChiseledStar(
      canvas,
      cx,
      cy - size * 0.02,
      r,
      r * 0.44,
      litColor: const Color(0xFFFFEDD5),
      midColor: const Color(0xFFFB923C),
      shadowColor: const Color(0xFF7C2D12),
    );
  }

  // ─── 3. Silver: 3D Faceted Diamond Star with Silver Wings ─────────────────
  void _drawSilverEmblem(Canvas canvas, double cx, double cy, double size) {
    // 3D Wing Arcs
    _drawSculptedWings(
      canvas,
      cx,
      cy + size * 0.12,
      size * 0.82,
      size * 0.32,
      colors: const [Color(0xFFFFFFFF), Color(0xFFCBD5E1), Color(0xFF475569)],
    );

    // 8-Point Compass Diamond Star
    _draw8PointDiamondStar(
      canvas,
      cx,
      cy - size * 0.06,
      size * 0.42,
      litColor: Colors.white,
      shadowColor: const Color(0xFF475569),
    );
  }

  // ─── 4. Gold: 3D Royal Monarch Crown with Jewels ──────────────────────────
  void _drawGoldCrownEmblem(Canvas canvas, double cx, double cy, double size) {
    _draw3DCrown(
      canvas,
      cx,
      cy,
      width: size * 0.82,
      height: size * 0.62,
      goldColors: const [
        Color(0xFFFFFBEB),
        Color(0xFFFDE047),
        Color(0xFFEAB308),
        Color(0xFFA16207),
        Color(0xFF713F12),
      ],
      jewelColor: const Color(0xFFEF4444), // Royal Ruby Jewel
    );
  }

  // ─── 5. Platinum: 3D Imperial Platinum Winged Crown ───────────────────────
  void _drawPlatinumEmblem(Canvas canvas, double cx, double cy, double size) {
    // Platinum Wings
    _drawSculptedWings(
      canvas,
      cx,
      cy + size * 0.15,
      size * 0.88,
      size * 0.34,
      colors: const [Color(0xFFFFFFFF), Color(0xFFBAE6FD), Color(0xFF0284C7)],
    );

    // Platinum Imperial Crown
    _draw3DCrown(
      canvas,
      cx,
      cy - size * 0.05,
      width: size * 0.74,
      height: size * 0.54,
      goldColors: const [
        Color(0xFFFFFFFF),
        Color(0xFFE0F2FE),
        Color(0xFF7DD3FC),
        Color(0xFF0284C7),
      ],
      jewelColor: const Color(0xFF00E5FF), // Icy Cyan Gem
    );
  }

  // ─── 6. Diamond: Masterpiece 3D Brilliant-Cut Gemstone ────────────────────
  void _drawDiamondGemEmblem(Canvas canvas, double cx, double cy, double size) {
    final dw = size * 0.82;
    final dh = size * 0.76;
    final topY = cy - dh * 0.46;
    final tableY = cy - dh * 0.16;
    final bottomY = cy + dh * 0.48;

    // Diamond Outer Silhouette
    final leftX = cx - dw * 0.48;
    final rightX = cx + dw * 0.48;
    final tableLeft = cx - dw * 0.28;
    final tableRight = cx + dw * 0.28;

    // 1. Table Facet (Top Flat Octagon/Trapezoid)
    final tablePath = Path()
      ..moveTo(tableLeft, topY)
      ..lineTo(tableRight, topY)
      ..lineTo(cx + dw * 0.36, tableY)
      ..lineTo(cx - dw * 0.36, tableY)
      ..close();

    final tablePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFFFF), Color(0xFFE0F7FA), Color(0xFFBAE6FD)],
      ).createShader(Rect.fromLTWH(leftX, topY, dw, dh));
    canvas.drawPath(tablePath, tablePaint);

    // 2. Upper Kite & Corner Facets
    final upperLeftPath = Path()
      ..moveTo(tableLeft, topY)
      ..lineTo(leftX, tableY)
      ..lineTo(cx - dw * 0.36, tableY)
      ..close();
    final upperLeftPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFFFF), Color(0xFF7DD3FC)],
      ).createShader(Rect.fromLTWH(leftX, topY, dw * 0.5, dh * 0.5));
    canvas.drawPath(upperLeftPath, upperLeftPaint);

    final upperRightPath = Path()
      ..moveTo(tableRight, topY)
      ..lineTo(rightX, tableY)
      ..lineTo(cx + dw * 0.36, tableY)
      ..close();
    final upperRightPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFE0F2FE), Color(0xFF0284C7)],
      ).createShader(Rect.fromLTWH(cx, topY, dw * 0.5, dh * 0.5));
    canvas.drawPath(upperRightPath, upperRightPaint);

    // 3. Lower Pavilion Triangular Facets (Pointing to Bottom Culet)
    final pCenter = Path()
      ..moveTo(cx - dw * 0.18, tableY)
      ..lineTo(cx + dw * 0.18, tableY)
      ..lineTo(cx, bottomY)
      ..close();
    final pCenterPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFE0F7FA), Color(0xFF0284C7), Color(0xFF0369A1)],
      ).createShader(Rect.fromLTWH(cx - dw * 0.2, tableY, dw * 0.4, bottomY - tableY));
    canvas.drawPath(pCenter, pCenterPaint);

    final pLeft = Path()
      ..moveTo(leftX, tableY)
      ..lineTo(cx - dw * 0.18, tableY)
      ..lineTo(cx, bottomY)
      ..close();
    final pLeftPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFBAE6FD), Color(0xFF0284C7), Color(0xFF082F49)],
      ).createShader(Rect.fromLTWH(leftX, tableY, dw * 0.5, bottomY - tableY));
    canvas.drawPath(pLeft, pLeftPaint);

    final pRight = Path()
      ..moveTo(rightX, tableY)
      ..lineTo(cx + dw * 0.18, tableY)
      ..lineTo(cx, bottomY)
      ..close();
    final pRightPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFF38BDF8), Color(0xFF0369A1), Color(0xFF021E2F)],
      ).createShader(Rect.fromLTWH(cx, tableY, dw * 0.5, bottomY - tableY));
    canvas.drawPath(pRight, pRightPaint);

    // Facet Outline Creases (Gives razor 3D crystal cut)
    final creasePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = Colors.white.withValues(alpha: 0.65);
    canvas.drawPath(tablePath, creasePaint);
    canvas.drawPath(pCenter, creasePaint);
    canvas.drawPath(pLeft, creasePaint);
    canvas.drawPath(pRight, creasePaint);
  }

  // ─── 7. Amora Black: Luxury Obsidian & 24K Gold Monarch Crown ────────────
  void _drawAmoraBlackEmblem(Canvas canvas, double cx, double cy, double size) {
    // 24K Gold Royal Wings
    _drawSculptedWings(
      canvas,
      cx,
      cy + size * 0.15,
      size * 0.90,
      size * 0.36,
      colors: const [
        Color(0xFFFFFBEB),
        Color(0xFFFBBF24),
        Color(0xFFB45309),
        Color(0xFF78350F),
      ],
    );

    // 24K Gold Crown with glowing Amora Magenta Heart/Jewel
    _draw3DCrown(
      canvas,
      cx,
      cy - size * 0.04,
      width: size * 0.78,
      height: size * 0.56,
      goldColors: const [
        Color(0xFFFFFBEB),
        Color(0xFFFDE047),
        Color(0xFFEAB308),
        Color(0xFFA16207),
        Color(0xFF713F12),
      ],
      jewelColor: const Color(0xFFFA22CC), // Amora Brand Magenta Jewel
    );
  }

  // ─── 3D Crown Sculpting Helper ───────────────────────────────────────────
  void _draw3DCrown(
    Canvas canvas,
    double cx,
    double cy, {
    required double width,
    required double height,
    required List<Color> goldColors,
    required Color jewelColor,
  }) {
    final left = cx - width * 0.5;
    final right = cx + width * 0.5;
    final top = cy - height * 0.5;
    final bottom = cy + height * 0.42;
    final bandTop = bottom - height * 0.22;

    // Crown Body Spikes Path (5 Peaks)
    final crownPath = Path()
      ..moveTo(left, bandTop)
      ..lineTo(left, top + height * 0.28) // Outer Left Peak
      ..lineTo(cx - width * 0.26, top + height * 0.42) // Valley
      ..lineTo(cx - width * 0.16, top + height * 0.14) // Mid Left Peak
      ..lineTo(cx, top + height * 0.35) // Valley
      ..lineTo(cx, top) // Center Tall Peak
      ..lineTo(cx, top + height * 0.35) // Valley
      ..lineTo(cx + width * 0.16, top + height * 0.14) // Mid Right Peak
      ..lineTo(cx + width * 0.26, top + height * 0.42) // Valley
      ..lineTo(right, top + height * 0.28) // Outer Right Peak
      ..lineTo(right, bandTop)
      ..close();

    final crownPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: goldColors,
      ).createShader(Rect.fromLTWH(left, top, width, height));
    canvas.drawPath(crownPath, crownPaint);

    // Chiseled Center Peak Shadow (Adds 3D relief)
    final centerShadow = Path()
      ..moveTo(cx, top)
      ..lineTo(cx + width * 0.16, top + height * 0.14)
      ..lineTo(cx, top + height * 0.35)
      ..close();
    final shadowPaint = Paint()..color = Colors.black.withValues(alpha: 0.22);
    canvas.drawPath(centerShadow, shadowPaint);

    // Crown Base Arch Band
    final bandRect = Rect.fromLTWH(left, bandTop, width, bottom - bandTop);
    final bandPath = Path()
      ..addRRect(RRect.fromRectAndRadius(bandRect, const Radius.circular(3)));
    final bandPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          goldColors.first,
          goldColors[math.min(1, goldColors.length - 1)],
          goldColors.last,
        ],
      ).createShader(bandRect);
    canvas.drawPath(bandPath, bandPaint);

    // 5 Spherical Golden Pearls atop each Peak
    final peakPositions = [
      Offset(left, top + height * 0.28),
      Offset(cx - width * 0.16, top + height * 0.14),
      Offset(cx, top),
      Offset(cx + width * 0.16, top + height * 0.14),
      Offset(right, top + height * 0.28),
    ];
    for (int i = 0; i < peakPositions.length; i++) {
      final pos = peakPositions[i];
      final pearlRadius = (i == 2) ? width * 0.055 : width * 0.042;
      _draw3DSphere(canvas, pos, pearlRadius, goldColors.first, goldColors.last);
    }

    // Central Radiant Faceted Gemstone in Base Band
    final gemCenter = Offset(cx, bandTop + (bottom - bandTop) * 0.5);
    final gemRadius = (bottom - bandTop) * 0.38;

    // Gem glow
    final gemGlow = Paint()
      ..color = jewelColor.withValues(alpha: 0.6)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawCircle(gemCenter, gemRadius * 1.5, gemGlow);

    // Gem body
    final gemPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.3, -0.3),
        colors: [Colors.white, jewelColor, jewelColor.withValues(alpha: 0.6)],
      ).createShader(Rect.fromCircle(center: gemCenter, radius: gemRadius));
    canvas.drawCircle(gemCenter, gemRadius, gemPaint);

    // Side mini gems in band
    final sideGemRadius = gemRadius * 0.65;
    for (final dx in [-width * 0.28, width * 0.28]) {
      final sideCenter = Offset(cx + dx, gemCenter.dy);
      final sidePaint = Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: [Colors.white, jewelColor.withValues(alpha: 0.8), Colors.black],
        ).createShader(Rect.fromCircle(center: sideCenter, radius: sideGemRadius));
      canvas.drawCircle(sideCenter, sideGemRadius, sidePaint);
    }
  }

  // ─── Sculpted Wings Helper ───────────────────────────────────────────────
  void _drawSculptedWings(
    Canvas canvas,
    double cx,
    double cy,
    double width,
    double height, {
    required List<Color> colors,
  }) {
    final wingPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ).createShader(Rect.fromCenter(center: Offset(cx, cy), width: width, height: height));

    // Left Wing (layered feathers)
    final leftWing = Path()
      ..moveTo(cx - width * 0.12, cy)
      ..cubicTo(
        cx - width * 0.25,
        cy - height * 0.65,
        cx - width * 0.45,
        cy - height * 0.85,
        cx - width * 0.50,
        cy - height * 0.70,
      )
      ..cubicTo(
        cx - width * 0.42,
        cy - height * 0.20,
        cx - width * 0.28,
        cy + height * 0.25,
        cx - width * 0.08,
        cy + height * 0.35,
      )
      ..close();
    canvas.drawPath(leftWing, wingPaint);

    // Right Wing
    final rightWing = Path()
      ..moveTo(cx + width * 0.12, cy)
      ..cubicTo(
        cx + width * 0.25,
        cy - height * 0.65,
        cx + width * 0.45,
        cy - height * 0.85,
        cx + width * 0.50,
        cy - height * 0.70,
      )
      ..cubicTo(
        cx + width * 0.42,
        cy - height * 0.20,
        cx + width * 0.28,
        cy + height * 0.25,
        cx + width * 0.08,
        cy + height * 0.35,
      )
      ..close();
    canvas.drawPath(rightWing, wingPaint);
  }

  // ─── 3D Chiseled Star Helper ─────────────────────────────────────────────
  void _draw3DChiseledStar(
    Canvas canvas,
    double cx,
    double cy,
    double outerR,
    double innerR, {
    required Color litColor,
    required Color midColor,
    required Color shadowColor,
  }) {
    const points = 5;
    const step = math.pi / points;
    final outerPoints = <Offset>[];
    final innerPoints = <Offset>[];

    for (int i = 0; i < points; i++) {
      final thetaOuter = -math.pi / 2 + i * 2 * math.pi / points;
      outerPoints.add(Offset(
        cx + outerR * math.cos(thetaOuter),
        cy + outerR * math.sin(thetaOuter),
      ));

      final thetaInner = thetaOuter + step;
      innerPoints.add(Offset(
        cx + innerR * math.cos(thetaInner),
        cy + innerR * math.sin(thetaInner),
      ));
    }

    final center = Offset(cx, cy);

    for (int i = 0; i < points; i++) {
      final pOuter = outerPoints[i];
      final pInnerRight = innerPoints[i];
      final pInnerLeft = innerPoints[(i - 1 + points) % points];

      // Lit Facet (Left side of peak)
      final leftFacet = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(pInnerLeft.dx, pInnerLeft.dy)
        ..lineTo(pOuter.dx, pOuter.dy)
        ..close();
      final leftPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [litColor, midColor],
        ).createShader(Rect.fromPoints(pInnerLeft, pOuter));
      canvas.drawPath(leftFacet, leftPaint);

      // Shadowed Facet (Right side of peak)
      final rightFacet = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(pOuter.dx, pOuter.dy)
        ..lineTo(pInnerRight.dx, pInnerRight.dy)
        ..close();
      final rightPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [midColor, shadowColor],
        ).createShader(Rect.fromPoints(pOuter, pInnerRight));
      canvas.drawPath(rightFacet, rightPaint);
    }
  }

  // ─── 8-Point Diamond Star Helper ─────────────────────────────────────────
  void _draw8PointDiamondStar(
    Canvas canvas,
    double cx,
    double cy,
    double radius, {
    required Color litColor,
    required Color shadowColor,
  }) {
    final primaryR = radius;
    final secondaryR = radius * 0.65;
    final innerR = radius * 0.28;

    for (int i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final isCardinal = (i % 2 == 0);
      final r = isCardinal ? primaryR : secondaryR;
      final peak = Offset(cx + r * math.cos(angle), cy + r * math.sin(angle));

      final leftAngle = angle - math.pi / 8;
      final rightAngle = angle + math.pi / 8;
      final leftValley = Offset(
        cx + innerR * math.cos(leftAngle),
        cy + innerR * math.sin(leftAngle),
      );
      final rightValley = Offset(
        cx + innerR * math.cos(rightAngle),
        cy + innerR * math.sin(rightAngle),
      );

      // Lit Facet
      final leftPath = Path()
        ..moveTo(cx, cy)
        ..lineTo(leftValley.dx, leftValley.dy)
        ..lineTo(peak.dx, peak.dy)
        ..close();
      final leftPaint = Paint()
        ..color = (i < 4) ? litColor : litColor.withValues(alpha: 0.75);
      canvas.drawPath(leftPath, leftPaint);

      // Shadow Facet
      final rightPath = Path()
        ..moveTo(cx, cy)
        ..lineTo(peak.dx, peak.dy)
        ..lineTo(rightValley.dx, rightValley.dy)
        ..close();
      final rightPaint = Paint()
        ..color = (i >= 4) ? shadowColor : shadowColor.withValues(alpha: 0.85);
      canvas.drawPath(rightPath, rightPaint);
    }
  }

  // ─── 3D Sphere Helper ────────────────────────────────────────────────────
  void _draw3DSphere(
      Canvas canvas, Offset center, double radius, Color light, Color dark) {
    final spherePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.35),
        colors: [Colors.white, light, dark],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, spherePaint);
  }

  // ─── Gleam Sweep Overlay Helper ──────────────────────────────────────────
  void _drawGleamSweep(Canvas canvas, Path clipPath, Rect rect) {
    canvas.save();
    canvas.clipPath(clipPath);

    final w = rect.width;
    final h = rect.height;
    final travel = w * 2.4;
    final startX = rect.left - w * 0.7 + travel * gleamProgress;

    final gleamRect = Rect.fromLTWH(startX, rect.top - h * 0.2, w * 0.35, h * 1.4);
    final gleamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.55),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(gleamRect);

    canvas.drawRect(gleamRect, gleamPaint);
    canvas.restore();
  }

  // ─── Sparkle Flares Helper ───────────────────────────────────────────────
  void _drawSparkles(Canvas canvas, Rect rect) {
    if (!isActive) return;

    // Top Right Shoulder Sparkle
    _drawStarSparkle(
      canvas,
      Offset(rect.left + rect.width * 0.82, rect.top + rect.height * 0.14),
      size: rect.width * 0.16,
      color: Colors.white,
    );

    // Bottom Left Crest Sparkle (smaller)
    _drawStarSparkle(
      canvas,
      Offset(rect.left + rect.width * 0.18, rect.top + rect.height * 0.62),
      size: rect.width * 0.10,
      color: theme.accentColor,
    );
  }

  void _drawStarSparkle(Canvas canvas, Offset center,
      {required double size, required Color color}) {
    final half = size * 0.5;
    final flarePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: 0.95),
          color.withValues(alpha: 0.4),
          color.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: half));

    final path = Path()
      ..moveTo(center.dx, center.dy - half)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + half, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + half)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - half, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - half)
      ..close();

    canvas.drawPath(path, flarePaint);
    canvas.drawCircle(center, size * 0.12, Paint()..color = Colors.white);
  }

  // ─── Shield Path Geometry ────────────────────────────────────────────────
  Path _getShieldPath(Rect rect) {
    final w = rect.width;
    final h = rect.height;
    final x = rect.left;
    final y = rect.top;

    final path = Path()
      ..moveTo(x + w * 0.5, y)
      ..quadraticBezierTo(x + w * 0.82, y + h * 0.02, x + w * 0.95, y + h * 0.12)
      ..lineTo(x + w * 0.96, y + h * 0.48)
      ..cubicTo(
        x + w * 0.94,
        y + h * 0.74,
        x + w * 0.62,
        y + h * 0.92,
        x + w * 0.50,
        y + h * 1.00,
      )
      ..cubicTo(
        x + w * 0.38,
        y + h * 0.92,
        x + w * 0.06,
        y + h * 0.74,
        x + w * 0.04,
        y + h * 0.48,
      )
      ..lineTo(x + w * 0.05, y + h * 0.12)
      ..quadraticBezierTo(x + w * 0.18, y + h * 0.02, x + w * 0.5, y)
      ..close();

    return path;
  }

  Path _getInsetShieldPath(Rect rect, double inset) {
    final insetRect = Rect.fromLTWH(
      rect.left + inset,
      rect.top + inset,
      rect.width - inset * 2,
      rect.height - inset * 2,
    );
    return _getShieldPath(insetRect);
  }

  @override
  bool shouldRepaint(covariant _Vip3DBadgePainter oldDelegate) {
    return oldDelegate.type != type ||
        oldDelegate.isActive != isActive ||
        oldDelegate.gleamProgress != gleamProgress;
  }
}
