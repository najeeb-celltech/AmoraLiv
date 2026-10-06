import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';

/// Immersive dark “live stage” used by splash, onboarding, and auth.
///
/// Live apps (Tango / Bigo / 17LIVE) keep these surfaces dark even when the
/// rest of the product has a light theme, so the video-like content and neon
/// accents carry the light.
class LiveStageShell extends StatelessWidget {
  final Widget child;
  final VoidCallback? onBack;

  const LiveStageShell({
    super.key,
    required this.child,
    this.onBack,
  });

  static const stage = Color(0xFF07060F);

  static ThemeData get theme {
    final base = buildDarkTheme();
    const colors = AmoraLivColors(
      muted: Color(0xFF9AA0B2),
      subtle: Color(0xFFC5C8D4),
      border: Color(0x33FFFFFF),
      inputFill: Color(0x14FFFFFF),
      card: Color(0xFF161320),
      ink: Color(0xFFF7F7FB),
    );
    return base.copyWith(
      scaffoldBackgroundColor: stage,
      extensions: [colors],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: theme,
      child: Builder(
        builder: (context) {
          SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemStatusBarContrastEnforced: false,
            systemNavigationBarColor: stage,
            systemNavigationBarIconBrightness: Brightness.light,
            systemNavigationBarContrastEnforced: false,
          ));
          final top = MediaQuery.paddingOf(context).top;
          return Scaffold(
            backgroundColor: stage,
            body: Stack(
              children: [
                Positioned.fill(child: LiveStageBackdrop()),
                child,
                if (onBack != null)
                  Positioned(
                    top: top + 2,
                    left: 6,
                    child: AmoraLivBackButton(
                      onPressed: onBack,
                      color: Colors.white,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class LiveStageBackdrop extends StatefulWidget {
  const LiveStageBackdrop({super.key});

  @override
  State<LiveStageBackdrop> createState() => _LiveStageBackdropState();
}

class _LiveStageBackdropState extends State<LiveStageBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: Duration(seconds: 10))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        return Stack(
          children: [
            ColoredBox(color: LiveStageShell.stage),
            _orb(
              alignment: Alignment(-1.15 + t * 0.12, -1.05),
              size: 340,
              color: Color(0xFFFA22CC).withValues(alpha: 0.42),
            ),
            _orb(
              alignment: Alignment(1.2 - t * 0.1, -0.55),
              size: 280,
              color: Color(0xFFA265DE).withValues(alpha: 0.38),
            ),
            _orb(
              alignment: Alignment(0.15, 1.15 - t * 0.08),
              size: 360,
              color: Color(0xFF51A2ED).withValues(alpha: 0.28),
            ),
            Positioned.fill(child: CustomPaint(painter: _GridPainter())),
            Positioned.fill(child: _Sparkles()),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.15),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.55),
                    ],
                    stops: [0, 0.42, 1],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _orb({
    required Alignment alignment,
    required double size,
    required Color color,
  }) {
    return Align(
      alignment: alignment,
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 48, sigmaY: 48),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035)
      ..strokeWidth = 1;
    const step = 36.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Sparkles extends StatelessWidget {
  const _Sparkles();

  static const _dots = <(double, double, double)>[
    (0.12, 0.18, 2.2),
    (0.78, 0.12, 1.6),
    (0.91, 0.34, 2.0),
    (0.18, 0.62, 1.4),
    (0.64, 0.48, 1.8),
    (0.42, 0.22, 1.5),
    (0.08, 0.84, 1.7),
    (0.88, 0.72, 2.1),
    (0.55, 0.78, 1.3),
  ];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _SparklePainter(),
        size: Size.infinite,
      ),
    );
  }
}

class _SparklePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.22);
    for (final d in _Sparkles._dots) {
      canvas.drawCircle(Offset(d.$1 * size.width, d.$2 * size.height), d.$3, paint);
    }
    final glow = Paint()
      ..color = Color(0xFFFA22CC).withValues(alpha: 0.18)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(Offset(size.width * 0.72, size.height * 0.28), 5, glow);
    canvas.drawCircle(Offset(size.width * 0.22, size.height * 0.4), 4, glow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

