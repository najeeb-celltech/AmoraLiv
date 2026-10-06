import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import 'auth_providers.dart';

class ProfileCompleteScreen extends ConsumerStatefulWidget {
  final VoidCallback onFinished;

  const ProfileCompleteScreen({
    super.key,
    required this.onFinished,
  });

  @override
  ConsumerState<ProfileCompleteScreen> createState() => _ProfileCompleteScreenState();
}

class _ProfileCompleteScreenState extends ConsumerState<ProfileCompleteScreen> with TickerProviderStateMixin {
  bool _saving = false;
  String? _error;

  Future<void> _finish() async {
    if (_saving) return;
    setState(() { _saving = true; _error = null; });
    try {
      final draft = ref.read(profileDraftProvider);
      final reg = ref.read(registrationDraftProvider);
      final profileRepo = ref.read(profileRepositoryProvider);
      await profileRepo.upsertProfileAndWallet(
        draft: draft,
        displayName: reg.displayName.isEmpty ? 'AmoraLiv User' : reg.displayName,
      );
      if (!mounted) return;
      widget.onFinished();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  late final AnimationController _cardController;
  late final Animation<double> _cardScale;
  late final Animation<double> _cardOpacity;
  late final Animation<Offset> _cardSlide;

  late final AnimationController _checkController;
  late final Animation<double> _checkScale;

  late final AnimationController _particleController;

  // Particle list configuration
  final List<_HeartParticle> _particles = [];
  final Random _random = Random();

  @override
  void initState() {
    super.initState();

    // 1. Card entry animations
    _cardController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1000),
    );

    _cardOpacity = CurvedAnimation(
      parent: _cardController,
      curve: Interval(0.0, 0.6, curve: Curves.easeOut),
    );

    _cardScale = CurvedAnimation(
      parent: _cardController,
      curve: Interval(0.0, 0.8, curve: Curves.elasticOut),
    );

    _cardSlide = Tween<Offset>(
      begin: Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _cardController,
      curve: Interval(0.0, 0.8, curve: Curves.easeOutCubic),
    ));

    // 2. Checkmark pulse animations
    _checkController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1200),
    );

    _checkScale = CurvedAnimation(
      parent: _checkController,
      curve: Curves.elasticOut,
    );

    // 3. Heart particle float animation
    _particleController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 3500),
    )..repeat();

    // Initialize random floating particles
    for (int i = 0; i < 8; i++) {
      _particles.add(_generateParticle(i));
    }

    // Sequence the entry animation
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cardController.forward().then((_) {
        _checkController.forward();
      });
    });
  }

  _HeartParticle _generateParticle(int index) {
    return _HeartParticle(
      startX: _random.nextDouble() * 280 - 140, // spread horizontally
      startY: 120.0 + _random.nextDouble() * 100, // vertical start zone
      size: 14.0 + _random.nextDouble() * 14.0,
      color: index % 2 == 0 
          ? Color(0xFFFA22CC).withValues(alpha: 0.75) // active pink
          : Color(0xFFFA22CC).withValues(alpha: 0.75), // active cyan
      speed: 0.8 + _random.nextDouble() * 1.2,
      drift: _random.nextDouble() * 40 - 20,
    );
  }

  @override
  void dispose() {
    _cardController.dispose();
    _checkController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkScaffold : Color(0xFFC7F9A2),
      body: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.3),
                radius: 1.2,
                colors: isDark
                    ? [
                        AppColors.darkSurface,
                        AppColors.darkScaffold,
                        AppColors.brandIndigo.withValues(alpha: 0.2),
                      ]
                    : [
                        Color(0xFFE2FCD0),
                        Color(0xFFC7F9A2),
                      ],
              ),
            ),
          ),

          // Floating Hearts particles layer
          AnimatedBuilder(
            animation: _particleController,
            builder: (context, child) {
              return Stack(
                children: _particles.map((particle) {
                  final progress = _particleController.value;
                  // Heart moves upwards
                  final currentY = particle.startY - (progress * 400 * particle.speed) % 400;
                  final currentDrift = sin(progress * 2 * pi + particle.startX) * particle.drift;
                  final opacity = (1.0 - (progress * particle.speed) % 1.0).clamp(0.0, 1.0);

                  return Positioned(
                    left: MediaQuery.of(context).size.width / 2 + particle.startX + currentDrift,
                    bottom: currentY,
                    child: Opacity(
                      opacity: opacity,
                      child: Icon(
                        Icons.favorite,
                        color: particle.color,
                        size: particle.size,
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),

          // Core Success Content Card
          Center(
            child: SlideTransition(
              position: _cardSlide,
              child: ScaleTransition(
                scale: _cardScale,
                child: FadeTransition(
                  opacity: _cardOpacity,
                  child: Container(
                    margin: EdgeInsets.symmetric(horizontal: 24.0),
                    padding: EdgeInsets.all(32.0),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkCard.withValues(alpha: 0.95)
                          : Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(32),
                      border: isDark
                          ? Border.all(color: AppColors.darkBorder)
                          : null,
                      boxShadow: [
                        BoxShadow(
                          color: context.amoraliv.ink.withValues(alpha: isDark ? 0.35 : 0.08),
                          blurRadius: 40,
                          offset: Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Animated pulsing checkmark success state
                        Center(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Pulse ring 2 (slow delay)
                              _AnimatedPulseRing(
                                controller: _checkController,
                                delay: 0.4,
                                size: 130,
                              ),
                              // Pulse ring 1 (fast)
                              _AnimatedPulseRing(
                                controller: _checkController,
                                delay: 0.0,
                                size: 100,
                              ),
                              // Main circular checkmark
                              ScaleTransition(
                                scale: _checkScale,
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Color(0xFFFA22CC), // Solid Cyan base
                                    boxShadow: [
                                      BoxShadow(
                                        color: Color(0xFFFA22CC),
                                        blurRadius: 16,
                                        offset: Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    Icons.check,
                                    color: Colors.white,
                                    size: 40,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 32),

                        // Title: Profile Complete
                        Text(
                          'Profile Complete',
                          style: TextStyle(
                            color: context.amoraliv.ink,
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 16),

                        // Subtitle text description
                        Text(
                          'Your Profile Is Ready. Start Discovering Meaningful Connections Today.',
                          style: TextStyle(
                            color: context.amoraliv.subtle,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            height: 1.45,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 40),

                        // Let's Begin Glow button
                        Container(
                          width: double.infinity,
                          height: 56,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFA22CC).withValues(alpha: 0.35),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: ElevatedButton(
                            onPressed: _saving ? null : _finish,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(28)),
                            ),
                            child: _saving
                                ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                : Text(
                                    'Start Discovering',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                          ),
                        ),
                        if (_error != null) ...[
                          SizedBox(height: 16),
                          Text(_error!, style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600), textAlign: TextAlign.center),
                        ],
                      ],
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
}

class _AnimatedPulseRing extends StatelessWidget {
  final AnimationController controller;
  final double delay;
  final double size;

  const _AnimatedPulseRing({
    required this.controller,
    required this.delay,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final progress = (controller.value - delay).clamp(0.0, 1.0);
        if (progress == 0.0) return SizedBox.shrink();

        final scale = 1.0 + (progress * 0.5);
        final opacity = 1.0 - progress;

        return Transform.scale(
          scale: scale,
          child: Opacity(
            opacity: opacity,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Color(0xFFFA22CC).withValues(alpha: 0.3),
                  width: 2.0,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HeartParticle {
  final double startX;
  final double startY;
  final double size;
  final Color color;
  final double speed;
  final double drift;

  const _HeartParticle({
    required this.startX,
    required this.startY,
    required this.size,
    required this.color,
    required this.speed,
    required this.drift,
  });
}
