import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';

/// Covers the wallet while Razorpay closes and coins are credited.
class PurchaseSettlingScreen extends StatelessWidget {
  const PurchaseSettlingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.brandIndigo.withValues(alpha: 0.12),
                      border: Border.all(
                        color: AppColors.brandIndigo.withValues(alpha: 0.28),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(strokeWidth: 3.2),
                    ),
                  ),
                  SizedBox(height: 24),
                  Text(
                    'Adding coins…',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: vox.ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.3,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Payment received. Crediting your wallet now.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: vox.subtle,
                      fontSize: 15,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PurchaseSuccessScreen extends StatefulWidget {
  final int coins;
  final int bonusCoins;
  const PurchaseSuccessScreen({
    super.key,
    required this.coins,
    this.bonusCoins = 0,
  });

  @override
  State<PurchaseSuccessScreen> createState() => _PurchaseSuccessScreenState();
}

class _PurchaseSuccessScreenState extends State<PurchaseSuccessScreen>
    with TickerProviderStateMixin {
  late final AnimationController _burst;
  late final AnimationController _pulse;
  final _player = FlutterRingtonePlayer();

  int get _total => widget.coins + widget.bonusCoins;

  @override
  void initState() {
    super.initState();
    _burst = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1400),
    )..forward();
    _pulse = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _celebrate();
  }

  Future<void> _celebrate() async {
    try {
      HapticFeedback.heavyImpact();
      await _player.playNotification(volume: 1, looping: false);
    } catch (_) {
      try {
        await SystemSound.play(SystemSoundType.alert);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _burst.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            AnimatedBuilder(
              animation: _burst,
              builder: (_, _) {
                return CustomPaint(
                  painter: _CoinBurstPainter(
                    progress: Curves.easeOut.transform(_burst.value),
                    color: AppColors.brandTeal,
                  ),
                  size: MediaQuery.sizeOf(context),
                );
              },
            ),
            Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScaleTransition(
                      scale: Tween(begin: 0.7, end: 1.0).animate(
                        CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
                      ),
                      child: Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [AppColors.brandTeal, AppColors.brandCyan],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            AppStyles.glowShadow(AppColors.brandTeal,
                                blur: 28, alpha: 0.4),
                          ],
                        ),
                        child: Icon(LucideIcons.coins,
                            color: Colors.white, size: 48),
                      ),
                    ),
                    SizedBox(height: 28),
                    Text(
                      'Purchase successful',
                      style: TextStyle(
                        color: vox.ink,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 10),
                    Text(
                      '+$_total coins added to your wallet',
                      style: TextStyle(
                        color: vox.subtle,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (widget.bonusCoins > 0) ...[
                      SizedBox(height: 6),
                      Text(
                        'Includes ${widget.bonusCoins} bonus coins',
                        style: TextStyle(
                          color: AppColors.brandTeal,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                    SizedBox(height: 36),
                    Container(
                      width: double.infinity,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: AppStyles.buttonGradient,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          AppStyles.glowShadow(const Color(0xFFFA22CC), blur: 16, alpha: 0.35),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text('Back to wallet', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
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
}

class PurchaseFailureScreen extends StatefulWidget {
  final String? message;
  const PurchaseFailureScreen({super.key, this.message});

  @override
  State<PurchaseFailureScreen> createState() => _PurchaseFailureScreenState();
}

class _PurchaseFailureScreenState extends State<PurchaseFailureScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake;

  @override
  void initState() {
    super.initState();
    _shake = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 500),
    )..forward();
    HapticFeedback.mediumImpact();
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final msg = (widget.message ?? '').trim().isEmpty
        ? 'Your payment could not be completed.'
        : widget.message!.trim();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedBuilder(
                  animation: _shake,
                  builder: (_, child) {
                    final t = Curves.elasticIn.transform(_shake.value);
                    final dx = math.sin(t * math.pi * 6) * 8 * (1 - t);
                    return Transform.translate(offset: Offset(dx, 0), child: child);
                  },
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.brandPink.withValues(alpha: 0.12),
                      border: Border.all(
                        color: AppColors.brandPink.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(LucideIcons.circleX,
                        color: AppColors.brandPink, size: 42),
                  ),
                ),
                SizedBox(height: 24),
                Text(
                  'Payment failed',
                  style: TextStyle(
                    color: vox.ink,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  msg,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: vox.subtle,
                    fontSize: 15,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 32),
                Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: AppStyles.buttonGradient,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      AppStyles.glowShadow(const Color(0xFFFA22CC), blur: 16, alpha: 0.35),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('Try again', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  ),
                ),
                SizedBox(height: 10),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text('Close', style: TextStyle(color: vox.muted)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CoinBurstPainter extends CustomPainter {
  final double progress;
  final Color color;
  _CoinBurstPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final center = Offset(size.width / 2, size.height * 0.38);
    final paint = Paint()..style = PaintingStyle.fill;
    const count = 18;
    for (var i = 0; i < count; i++) {
      final angle = (i / count) * math.pi * 2;
      final dist = 40 + progress * (90 + (i % 3) * 28);
      final opacity = (1 - progress).clamp(0.0, 1.0);
      paint.color = color.withValues(alpha: 0.18 + opacity * 0.35);
      final p = Offset(
        center.dx + math.cos(angle) * dist,
        center.dy + math.sin(angle) * dist,
      );
      canvas.drawCircle(p, 5 + (i % 3).toDouble(), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CoinBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
