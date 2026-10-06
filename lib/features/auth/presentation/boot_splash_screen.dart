import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_brand.dart';
import 'live_stage_shell.dart';

/// Animated boot splash — wordmark and gift rain. No native circle.
class BootSplashScreen extends StatefulWidget {
  const BootSplashScreen({super.key});

  @override
  State<BootSplashScreen> createState() => _BootSplashScreenState();
}

class _BootSplashScreenState extends State<BootSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  String _version = '';

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _version = 'v${info.version}');
    } catch (_) {
      if (!mounted) return;
      setState(() => _version = 'v1.0.0');
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Theme(
      data: LiveStageShell.theme,
      child: Scaffold(
        backgroundColor: LiveStageShell.stage,
        body: Stack(
          fit: StackFit.expand,
          children: [
            LiveStageBackdrop(),
            LiveStageFloaters(count: 20, opacity: 0.3),
            Center(
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (context, _) {
                  final s = 0.96 + (_pulse.value * 0.06);
                  final glow = 0.22 + _pulse.value * 0.22;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 168,
                        height: 168,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            ImageFiltered(
                              imageFilter: ImageFilter.blur(
                                sigmaX: 28,
                                sigmaY: 28,
                              ),
                              child: Opacity(
                                opacity: glow,
                                child: Image.asset(
                                  'assets/branding/fav_icon.png',
                                  width: 120,
                                  height: 120,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                            Transform.scale(
                              scale: s,
                              child: Image.asset(
                                'assets/branding/fav_icon.png',
                                width: 112,
                                height: 112,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.high,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 10),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 28),
                        child: Image.asset(
                          AmoraLivBrandLogo.logoText,
                          height: 48,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, _, _) => Text(
                            'Amora Liv',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Go live. Send gifts. Be seen.',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            Positioned(
              left: 22,
              right: 22,
              bottom: bottom + 18,
              child: Row(
                children: [
                  Text(
                    _version,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.62),
                      letterSpacing: 0.3,
                    ),
                  ),
                  Spacer(),
                  _GoingLiveDots(pulse: _pulse),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoingLiveDots extends StatelessWidget {
  final Animation<double> pulse;
  const _GoingLiveDots({required this.pulse});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulse,
      builder: (context, _) {
        return Row(
          children: [
            Text(
              'Going live',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
            SizedBox(width: 8),
            for (var i = 0; i < 3; i++) ...[
              Opacity(
                opacity: (0.28 +
                        (((pulse.value + i * 0.33) % 1.0) * 0.72))
                    .clamp(0.28, 1),
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              if (i < 2) SizedBox(width: 4),
            ],
          ],
        );
      },
    );
  }
}

/// Rising gifts, coins, hearts, and LIVE chips — Tango-style stage rain.
class LiveStageFloaters extends StatefulWidget {
  final int count;
  final double opacity;
  const LiveStageFloaters({
    super.key,
    this.count = 16,
    this.opacity = 1,
  });

  @override
  State<LiveStageFloaters> createState() => _LiveStageFloatersState();
}

class _LiveStageFloatersState extends State<LiveStageFloaters>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: Duration(seconds: 14))
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  static final _items = <_FloaterSpec>[
    _FloaterSpec.gift('🎁', 0.08, 0.12, 34, 0.55, 18, 0.00, 0.4),
    _FloaterSpec.gift('🌹', 0.78, 0.05, 30, 0.42, 22, 0.12, -0.3),
    _FloaterSpec.live(0.18, 0.28, 0.38, 14, 0.22),
    _FloaterSpec.gift('💎', 0.88, 0.22, 28, 0.62, 16, 0.31, 0.5),
    _FloaterSpec.coin(0.62, 0.08, 26, 0.48, 20, 0.18),
    _FloaterSpec.gift('👑', 0.42, 0.00, 32, 0.34, 24, 0.44, -0.2),
    _FloaterSpec.heart(0.12, 0.55, 22, 0.70, 12, 0.08),
    _FloaterSpec.gift('🔥', 0.91, 0.48, 26, 0.52, 18, 0.55, 0.25),
    _FloaterSpec.live(0.72, 0.62, 0.44, 16, 0.61),
    _FloaterSpec.gift('🦄', 0.28, 0.18, 30, 0.40, 20, 0.27, -0.45),
    _FloaterSpec.coin(0.05, 0.72, 22, 0.58, 14, 0.73),
    _FloaterSpec.heart(0.82, 0.78, 20, 0.66, 10, 0.39),
    _FloaterSpec.gift('❤️', 0.52, 0.42, 24, 0.50, 16, 0.66, 0.15),
    _FloaterSpec.viewers(0.34, 0.68, 0.36, 12, 0.81),
    _FloaterSpec.gift('⭐', 0.95, 0.88, 22, 0.46, 14, 0.90, 0.35),
    _FloaterSpec.live(0.48, 0.88, 0.40, 18, 0.15),
    _FloaterSpec.gift('🎤', 0.22, 0.82, 26, 0.54, 16, 0.48, -0.2),
    _FloaterSpec.coin(0.68, 0.34, 20, 0.72, 12, 0.92),
    _FloaterSpec.heart(0.38, 0.12, 18, 0.60, 11, 0.77),
    _FloaterSpec.gift('💫', 0.58, 0.58, 28, 0.44, 20, 0.05, 0.5),
  ];

  @override
  Widget build(BuildContext context) {
    final specs = _items.take(widget.count).toList();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          return LayoutBuilder(
            builder: (context, box) {
              return Stack(
                children: [
                  for (final spec in specs) _positioned(spec, t, box.biggest),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _positioned(_FloaterSpec spec, double t, Size size) {
    final travel = (spec.y0 + t * spec.speed) % 1.18;
    final y = size.height * (1.08 - travel);
    final sway = math.sin((t + spec.phase) * math.pi * 2) * spec.sway;
    final x = size.width * spec.x + sway;
    final fade = travel < 0.08
        ? travel / 0.08
        : travel > 0.92
            ? (1.08 - travel) / 0.16
            : 1.0;
    final rot = spec.spin * math.sin((t + spec.phase) * math.pi * 2);
    return Positioned(
      left: x - spec.size / 2,
      top: y,
      child: Opacity(
        opacity: (fade * spec.opacity * widget.opacity).clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: rot,
          child: spec.build(),
        ),
      ),
    );
  }
}

class _FloaterSpec {
  final double x;
  final double y0;
  final double size;
  final double speed;
  final double sway;
  final double phase;
  final double spin;
  final double opacity;
  final Widget Function() build;

  const _FloaterSpec._({
    required this.x,
    required this.y0,
    required this.size,
    required this.speed,
    required this.sway,
    required this.phase,
    required this.spin,
    required this.opacity,
    required this.build,
  });

  factory _FloaterSpec.gift(
    String emoji,
    double x,
    double y0,
    double size,
    double speed,
    double sway,
    double phase,
    double spin,
  ) {
    return _FloaterSpec._(
      x: x,
      y0: y0,
      size: size,
      speed: speed,
      sway: sway,
      phase: phase,
      spin: spin,
      opacity: 0.92,
      build: () => Text(emoji, style: TextStyle(fontSize: size * 0.78)),
    );
  }

  factory _FloaterSpec.heart(
    double x,
    double y0,
    double size,
    double speed,
    double sway,
    double phase,
  ) {
    return _FloaterSpec._(
      x: x,
      y0: y0,
      size: size,
      speed: speed,
      sway: sway,
      phase: phase,
      spin: 0.2,
      opacity: 0.88,
      build: () => Icon(
        Iconsax.heart,
        size: size,
        color: AppColors.brandPrimary.withValues(alpha: 0.9),
      ),
    );
  }

  factory _FloaterSpec.coin(
    double x,
    double y0,
    double size,
    double speed,
    double sway,
    double phase,
  ) {
    return _FloaterSpec._(
      x: x,
      y0: y0,
      size: size,
      speed: speed,
      sway: sway,
      phase: phase,
      spin: 0.8,
      opacity: 0.9,
      build: () => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF3B0), Color(0xFFFFC107), Color(0xFFFF8F00)],
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0xFFFFC107).withValues(alpha: 0.45),
              blurRadius: 10,
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Icon(Iconsax.coin_1, size: size * 0.52, color: Color(0xFF7A4E00)),
      ),
    );
  }

  factory _FloaterSpec.live(
    double x,
    double y0,
    double speed,
    double sway,
    double phase,
  ) {
    return _FloaterSpec._(
      x: x,
      y0: y0,
      size: 52,
      speed: speed,
      sway: sway,
      phase: phase,
      spin: 0.08,
      opacity: 0.95,
      build: () => Container(
        padding: EdgeInsets.fromLTRB(8, 4, 9, 4),
        decoration: BoxDecoration(
          color: AppColors.brandPrimary,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: AppColors.brandPrimary.withValues(alpha: 0.4),
              blurRadius: 10,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Iconsax.video, size: 11, color: Colors.white),
            SizedBox(width: 4),
            Text(
              'LIVE',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: 0.8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  factory _FloaterSpec.viewers(
    double x,
    double y0,
    double speed,
    double sway,
    double phase,
  ) {
    return _FloaterSpec._(
      x: x,
      y0: y0,
      size: 56,
      speed: speed,
      sway: sway,
      phase: phase,
      spin: 0.05,
      opacity: 0.88,
      build: () => Container(
        padding: EdgeInsets.fromLTRB(8, 4, 9, 4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.42),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Iconsax.eye, size: 11, color: Colors.white),
            SizedBox(width: 4),
            Text(
              '2.4k',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
