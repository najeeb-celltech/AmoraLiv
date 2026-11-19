import 'package:flutter/material.dart';
import 'package:amoraliv/core/theme/app_theme.dart';

import '../../auth/presentation/live_auth_widgets.dart';
import '../../auth/presentation/live_stage_shell.dart';

class OnboardingPageData {
  final String imagePath;
  final String title;
  final String accent;
  final String description;
  final String badge;

  OnboardingPageData({
    required this.imagePath,
    required this.title,
    required this.accent,
    required this.description,
    required this.badge,
  });
}

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const OnboardingScreen({super.key, required this.onFinished});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingPageData> _pages = [
    OnboardingPageData(
      imagePath: 'assets/images/live/live_onboard_watch.jpg',
      title: 'Watch who\'s ',
      accent: 'live',
      description:
          'Rooms light up around you — music, talk, games. Comment, share, and watch creators performing right now.',
      badge: 'DISCOVER',
    ),
    OnboardingPageData(
      imagePath: 'assets/images/live/live_onboard_gifts.jpg',
      title: 'Gift the ',
      accent: 'moment',
      description:
          'Cheer with coins, drop a spark, comment in the moment, and share it with friends.',
      badge: 'GIFTS',
    ),
    OnboardingPageData(
      imagePath: 'assets/images/live/live_onboard_golive.jpg',
      title: 'Take the ',
      accent: 'stage',
      description:
          'Go live, host voice rooms, and earn when the crowd shows up for you.',
      badge: 'GO LIVE',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onFinished();
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _currentPage == _pages.length - 1;

    return LiveStageShell(
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: SizedBox(
                height: 36,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: last
                      ? const SizedBox.shrink()
                      : _OnboardingSkipPill(onPressed: widget.onFinished),
                ),
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _pages.length,
              onPageChanged: _onPageChanged,
              itemBuilder: (context, index) {
                final page = _pages[index];
                return _OnboardSlide(page: page);
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (index) {
                      final isActive = _currentPage == index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 7,
                        width: isActive ? 22 : 7,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          gradient: isActive ? _onboardingBrandGradient : null,
                          color: isActive ? null : Colors.white.withValues(alpha: 0.22),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 50,
                    child: Center(
                      child: last
                          ? _OnboardingCompactStartButton(onPressed: _nextPage)
                          : _OnboardingNextCircleButton(onPressed: _nextPage),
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
}

const LinearGradient _onboardingBrandGradient = LinearGradient(
  colors: [
    Color(0xFFFA22CC),
    Color(0xFF936CE0),
    Color(0xFF34ACEA),
  ],
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
);

List<BoxShadow> _onboardingGlowShadow() => [
      BoxShadow(
        color: const Color(0xFFFA22CC).withValues(alpha: 0.36),
        blurRadius: 18,
        offset: const Offset(0, 6),
      ),
    ];

/// Subtle translucent pill button placed in the top-right safe area to skip onboarding.
class _OnboardingSkipPill extends StatelessWidget {
  final VoidCallback onPressed;
  const _OnboardingSkipPill({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const ValueKey('onboarding_skip_button'),
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          child: Text(
            'Skip',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact circular arrow button for advancing through onboarding slides.
class _OnboardingNextCircleButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _OnboardingNextCircleButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Next',
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: _onboardingBrandGradient,
          boxShadow: _onboardingGlowShadow(),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const ValueKey('onboarding_next_button'),
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: const Center(
              child: Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact gradient pill button for finishing onboarding on the final slide.
class _OnboardingCompactStartButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _OnboardingCompactStartButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(21),
        gradient: _onboardingBrandGradient,
        boxShadow: _onboardingGlowShadow(),
      ),
      child: ElevatedButton(
        key: const ValueKey('onboarding_get_started_button'),
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          minimumSize: const Size(0, 42),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(21),
          ),
        ),
        child: const Text(
          'Get Started',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}

class _OnboardSlide extends StatelessWidget {
  final OnboardingPageData page;
  const _OnboardSlide({required this.page});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFFFA22CC).withValues(alpha: 0.22),
                    blurRadius: 28,
                    offset: Offset(0, 14),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    page.imagePath,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xCC07060F)],
                        stops: [0.55, 1],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 14,
                    top: 14,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: context.amoraliv.ink.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                      ),
                      child: Text(
                        page.badge,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.3,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 14,
                    top: 14,
                    child: LivePulseBadge(),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 22),
          LiveHeroTitle(
            leading: page.title,
            accent: page.accent,
            fontSize: 30,
          ),
          SizedBox(height: 10),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              page.description,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.68),
                fontSize: 15,
                fontWeight: FontWeight.w500,
                height: 1.45,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
