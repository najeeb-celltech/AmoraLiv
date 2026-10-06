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
              padding: EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (index) {
                      final isActive = _currentPage == index;
                      return AnimatedContainer(
                        duration: Duration(milliseconds: 220),
                        margin: EdgeInsets.symmetric(horizontal: 4),
                        height: 7,
                        width: isActive ? 22 : 7,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          gradient: isActive
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFFFA22CC),
                                    Color(0xFF936CE0),
                                    Color(0xFF34ACEA),
                                  ],
                                )
                              : null,
                          color: isActive ? null : Colors.white.withValues(alpha: 0.22),
                        ),
                      );
                    }),
                  ),
                  SizedBox(height: 22),
                  LiveGradientButton(
                    label: last ? 'Get Started' : 'Next',
                    onPressed: _nextPage,
                  ),
                  SizedBox(height: 8),
                  SizedBox(
                    height: 44,
                    child: last
                        ? SizedBox.shrink()
                        : TextButton(
                            onPressed: widget.onFinished,
                            child: Text(
                              'SKIP',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.55),
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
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
}

class _OnboardSlide extends StatelessWidget {
  final OnboardingPageData page;
  const _OnboardSlide({required this.page});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 56, 20, 8),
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
