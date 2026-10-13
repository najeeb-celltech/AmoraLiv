import 'package:flutter/material.dart';
import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/env/app_env.dart';
import '../../../core/presence/presence_service.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../calls/data/call_reliability_service.dart';
import '../../calls/data/callkit_service.dart';
import '../../calls/presentation/incoming_call_listener.dart';
import '../../chat/presentation/chat_notify_listener.dart';
import '../../history/presentation/history_screen.dart';
import '../../notifications/presentation/notification_inbox_listener.dart';
import '../../live/presentation/go_live_preparation_screen.dart';
import '../../social/presentation/feed_screen.dart';
import '../../wallet/presentation/wallet_providers.dart';
import '../../wallet/presentation/wallet_screen.dart';
import '../../live/presentation/live_discover_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;
  bool _navVisible = true;

  /// Build Feed immediately; other tabs wait until first visit so they
  /// don't race the home feed for Appwrite / GPS on launch.
  final List<Widget?> _tabs = [FeedScreen(), null, null, null, null];

  static const _items = <AmoraLivNavItem>[
    AmoraLivNavItem(icon: Icons.thumb_up_rounded, label: 'For You'),
    AmoraLivNavItem(icon: Icons.groups_rounded, label: 'Following'),
    AmoraLivNavItem(icon: Icons.search_rounded, label: 'Explore'),
    AmoraLivNavItem(isCoins: true, label: 'Coins'),
    AmoraLivNavItem(icon: Icons.chat_outlined, label: 'Chat'),
  ];

  @override
  void initState() {
    super.initState();
    PresenceService.instance.start();
    WalletRefreshBridge.attach(() {
      if (!mounted) return;
      ref.read(walletRefreshTickProvider.notifier).state++;
    });
    if (AppEnv.enablePrivateCalls) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await CallkitService.instance.onAppReady();
        if (!mounted) return;
        await CallReliabilityService.instance.maybePrompt(context);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeOpenWallet());
  }

  @override
  void dispose() {
    WalletRefreshBridge.detach();
    PresenceService.instance.stop();
    super.dispose();
  }

  void _ensureTab(int i) {
    if (_tabs[i] != null) return;
    _tabs[i] = switch (i) {
      1 => FeedScreen(initialScopeIndex: 1),
      2 => LiveDiscoverScreen(),
      3 => WalletScreen(),
      4 => HistoryScreen(),
      _ => FeedScreen(),
    };
  }

  void _selectTab(int i) {
    _ensureTab(i);
    setState(() {
      _index = i;
      _navVisible = true;
    });
    ref.read(homeTabIndexProvider.notifier).state = i;
  }

  Future<void> _openCreate() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GoLivePreparationScreen()),
    );
  }

  Future<void> _maybeOpenWallet() async {
    if (!ref.read(pendingWalletOpenProvider)) return;
    ref.read(pendingWalletOpenProvider.notifier).state = false;
    if (!mounted) return;
    await openWalletScreen(context, ref);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(homeTabIndexProvider, (prev, next) {
      if (next != _index) _selectTab(next);
    });
    ref.listen<bool>(pendingWalletOpenProvider, (prev, next) {
      if (next == true) _maybeOpenWallet();
    });

    final isProfileTab = _index == 3;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final statusOverlay = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: (isProfileTab || isDark) ? Brightness.light : Brightness.dark,
      statusBarBrightness: (isProfileTab || isDark) ? Brightness.dark : Brightness.light,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    );

    Widget shell = ChatNotifyListener(
      child: NotificationInboxListener(
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: statusOverlay,
          child: Scaffold(
            backgroundColor: isDark ? Color(0xFF0B0A14) : Colors.white,
            body: Stack(
              children: [
                Positioned.fill(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification is ScrollUpdateNotification) {
                        final dy = notification.scrollDelta ?? 0.0;
                        if (dy > 1.5) {
                          // Instantly hide on the very first pixel of scrolling down
                          if (_navVisible) {
                            setState(() => _navVisible = false);
                          }
                        } else if (dy < -1.5) {
                          // Instantly show on the very first pixel of scrolling up
                          if (!_navVisible) {
                            setState(() => _navVisible = true);
                          }
                        }
                      } else if (notification is UserScrollNotification) {
                        if (notification.direction == ScrollDirection.reverse) {
                          if (_navVisible) setState(() => _navVisible = false);
                        } else if (notification.direction == ScrollDirection.forward) {
                          if (!_navVisible) setState(() => _navVisible = true);
                        }
                      }
                      if (notification.metrics.pixels <= 10 && !_navVisible) {
                        setState(() => _navVisible = true);
                      }
                      return false;
                    },
                    child: RepaintBoundary(
                      child: IndexedStack(
                        index: _index,
                        children: [
                          _tabs[0] ?? const SizedBox.shrink(),
                          _tabs[1] ?? const SizedBox.shrink(),
                          _tabs[2] ?? const SizedBox.shrink(),
                          _tabs[3] ?? const SizedBox.shrink(),
                          _tabs[4] ?? const SizedBox.shrink(),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: AnimatedSlide(
                    duration: Duration(milliseconds: 160),
                    curve: Curves.fastOutSlowIn,
                    offset: _navVisible ? Offset.zero : Offset(0, 1.35),
                    child: AnimatedOpacity(
                      duration: Duration(milliseconds: 140),
                      curve: Curves.easeOutCubic,
                      opacity: _navVisible ? 1.0 : 0.0,
                      child: IgnorePointer(
                        ignoring: !_navVisible,
                        child: AmoraLivBottomNav(
                          items: _items,
                          currentIndex: _index,
                          onTap: _selectTab,
                          onCreate: _openCreate,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (AppEnv.enablePrivateCalls) {
      shell = IncomingCallListener(child: shell);
    }
    return shell;
  }
}

class AmoraLivNavItem {
  final IconData? icon;
  final String label;
  final bool isCoins;
  const AmoraLivNavItem({
    this.icon,
    required this.label,
    this.isCoins = false,
  });
}

class AmoraLivBottomNav extends StatelessWidget {
  final List<AmoraLivNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onCreate;

  const AmoraLivBottomNav({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    const barHeight = 72.0;
    const fabSize = 54.0;
    const fabElevation = 10.0;
    final totalHeight = barHeight + fabElevation + fabSize + bottomInset;

    return SizedBox(
      height: totalHeight,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // 1. Solid Black Navigation Bar Container seamlessly covering phone's system navbar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: barHeight + bottomInset,
            child: Container(
              color: Colors.black,
              child: SafeArea(
                top: false,
                left: false,
                right: false,
                child: SizedBox(
                  height: barHeight,
                  child: Stack(
                    children: [
                      // Hairline divider on top
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          height: 0.6,
                          color: Color(0xFF1E1E1E),
                        ),
                      ),

                      // Navigation Tab items
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: items.length == 5
                            ? List.generate(5, (i) => _item(context, i))
                            : items.length == 4
                                ? [
                                    _item(context, 0),
                                    _item(context, 1),
                                    SizedBox(width: 58),
                                    _item(context, 2),
                                    _item(context, 3),
                                  ]
                                : List.generate(
                                    items.length, (i) => _item(context, i)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 2. Video icon floating above top edge of nav bar, exactly matching reference image
          Positioned(
            bottom: barHeight + bottomInset + fabElevation,
            child: _CenterVideoFab(onTap: onCreate, size: fabSize),
          ),
        ],
      ),
    );
  }

  Widget _item(BuildContext context, int i) {
    final active = i == currentIndex;
    final it = items[i];

    return Expanded(
      child: TapBounce(
        onTap: () => onTap(i),
        child: Container(
          color: Colors.transparent, // expand touch target
          padding: EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (it.isCoins)
                CustomPaint(
                  size: Size(24, 24),
                  painter: _CoinsIconPainter(
                    color: active ? Colors.white : Color(0xFF7E7E7E),
                  ),
                )
              else
                Icon(
                  it.icon,
                  size: 24,
                  color: active ? Colors.white : Color(0xFF7E7E7E),
                ),
              SizedBox(height: 4),
              Text(
                it.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 11.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? Colors.white : Color(0xFF7E7E7E),
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterVideoFab extends StatelessWidget {
  final VoidCallback onTap;
  final double size;

  const _CenterVideoFab({
    required this.onTap,
    this.size = 52,
  });

  @override
  Widget build(BuildContext context) {
    return TapBounce(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: context.amoraliv.ink.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
            BoxShadow(
              color: const Color(0xFFFA22CC).withValues(alpha: 0.35),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Icon(
            Icons.videocam_rounded,
            color: Colors.white,
            size: 26,
          ),
        ),
      ),
    );
  }
}

class _CoinsIconPainter extends CustomPainter {
  final Color color;
  const _CoinsIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h * 0.40;
    final rw = w * 0.42;
    final rh = h * 0.22;
    final dy = h * 0.20;

    // Top oval
    final topRect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: rw * 2,
      height: rh * 2,
    );
    canvas.drawOval(topRect, paint);

    // Sides & bottom arc
    final path = Path()
      ..moveTo(cx - rw, cy)
      ..lineTo(cx - rw, cy + dy)
      ..arcTo(
        Rect.fromCenter(
          center: Offset(cx, cy + dy),
          width: rw * 2,
          height: rh * 2,
        ),
        3.14159265,
        -3.14159265,
        false,
      )
      ..lineTo(cx + rw, cy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CoinsIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
