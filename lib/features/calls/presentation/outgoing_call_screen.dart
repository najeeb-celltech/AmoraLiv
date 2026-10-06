import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../data/active_call_store.dart';
import '../data/calls_repository.dart';
import 'calls_providers.dart';
import 'zego_call_view.dart';

class OutgoingCallScreen extends ConsumerStatefulWidget {
  final String calleeAuthId;
  final String calleeName;
  final String kind; // audio | video
  const OutgoingCallScreen({
    super.key,
    required this.calleeAuthId,
    required this.calleeName,
    required this.kind,
  });

  @override
  ConsumerState<OutgoingCallScreen> createState() => _OutgoingCallScreenState();
}

class _OutgoingCallScreenState extends ConsumerState<OutgoingCallScreen> {
  StartCallResult? _call;
  bool _preparing = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Mark this device busy the instant the user starts dialing so any
    // incoming call that arrives mid-dial is auto-rejected as busy.
    ActiveCallStore.instance.beginDialing();
    _start();
  }

  @override
  void dispose() {
    ActiveCallStore.instance.endDialing();
    final c = _call;
    if (c != null) ActiveCallStore.instance.leave(c.callId);
    super.dispose();
  }

  Future<void> _start() async {
    // Request runtime permissions
    final needed = widget.kind == 'video'
        ? [Permission.microphone, Permission.camera]
        : [Permission.microphone];
    final statuses = await needed.request();
    if (statuses.values.any((s) => !s.isGranted)) {
      if (mounted) {
        setState(() {
          _preparing = false;
          _error = widget.kind == 'video'
              ? 'Mic and camera access are required to start a video call.'
              : 'Microphone access is required to start a call.';
        });
      }
      return;
    }
    try {
      final call = await ref.read(callsRepositoryProvider).startCall(
            calleeAuthId: widget.calleeAuthId,
            kind: widget.kind,
          );
      ActiveCallStore.instance.enter(call.callId);
      if (!mounted) {
        // Screen was dismissed while startCall was in flight — cancel so the
        // callee isn't left ringing and we don't stay busy forever.
        ActiveCallStore.instance.leave(call.callId);
        try {
          await ref
              .read(callsRepositoryProvider)
              .stopCall(call.callId, endReason: 'caller_cancelled');
        } catch (_) {}
        return;
      }
      setState(() {
        _call = call;
        _preparing = false;
      });
    } catch (e) {
      ActiveCallStore.instance.endDialing();
      if (!mounted) return;
      setState(() {
        _preparing = false;
        _error = _friendlyError(e.toString());
      });
    }
  }

  String _friendlyError(String raw) {
    final msg = raw.toLowerCase();
    if (msg.contains('user_busy')) {
      return '${widget.calleeName} is on another call right now. Please try again in a little while.';
    }
    if (msg.contains('insufficient_coins')) {
      return 'You don\'t have enough coins to start this call. Add coins and try again.';
    }
    if (msg.contains('must be between a boy and a girl')) {
      return 'Calls are only available between a boy and a girl.';
    }
    return 'Unable to start the call. Please try again.';
  }

  Future<void> _bailOut() async {
    // Fire-and-forget cancel of any half-created call server-side; UI pops
    // immediately so the user is never stuck.
    if (mounted) Navigator.of(context, rootNavigator: true).maybePop();
    final c = _call;
    if (c != null) {
      unawaited(() async {
        try {
          await ref
              .read(callsRepositoryProvider)
              .stopCall(c.callId, endReason: 'caller_cancelled');
        } catch (_) {}
      }());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_preparing) {
      return _DialerShell(
        name: widget.calleeName,
        subtitle: widget.kind == 'video' ? 'Video call · Connecting' : 'Voice call · Dialing',
        onHangup: _bailOut,
      );
    }
    if (_error != null || _call == null) {
      return _ErrorCallShell(
        message: _error ?? 'Unable to start call',
        onClose: () => Navigator.of(context, rootNavigator: true).maybePop(),
      );
    }
    return ZegoCallView(
      callId: _call!.callId,
      roomId: _call!.roomId,
      token: _call!.token,
      appId: _call!.zegoAppId,
      zegoUserId: _call!.zegoUserId,
      kind: _call!.kind,
      remoteName: widget.calleeName,
      isCaller: true,
    );
  }
}

/// Dialer shell used *before* ZEGO connects — mirrors a traditional phone
/// dialer with the callee's avatar, ringing rings, and a hangup button so it
/// never feels like a bare loading spinner.
class _DialerShell extends StatefulWidget {
  final String name;
  final String subtitle;
  final VoidCallback onHangup;
  const _DialerShell({required this.name, required this.subtitle, required this.onHangup});

  @override
  State<_DialerShell> createState() => _DialerShellState();
}

class _DialerShellState extends State<_DialerShell> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: Duration(milliseconds: 1600))..repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final initial = widget.name.trim().isEmpty ? '?' : widget.name.trim().characters.first.toUpperCase();
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: AppColors.brandDark,
      body: SizedBox(
        width: size.width,
        height: size.height,
        child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1a1442), AppColors.brandDark],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(height: 24),
              Text(
                widget.subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.6),
                  fontSize: 13,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Spacer(),
              SizedBox(
                width: 280,
                height: 280,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _pulse,
                      builder: (_, _) => CustomPaint(
                        size: Size(280, 280),
                        painter: _DialerRingPainter(progress: _pulse.value),
                      ),
                    ),
                    Container(
                      width: 148,
                      height: 148,
                      padding: EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [AppColors.brandCyan, AppColors.brandIndigo, AppColors.brandPink],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.brandPink.withValues(alpha: 0.4),
                            blurRadius: 42,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [AppColors.brandIndigo, AppColors.brandPink],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          initial,
                          style: TextStyle(color: Colors.white, fontSize: 60, fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 30),
              Text(
                widget.name,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4,
                ),
              ),
              SizedBox(height: 12),
              AnimatedBuilder(
                animation: _pulse,
                builder: (_, _) {
                  final dots = (1 + (_pulse.value * 3).floor()).clamp(1, 3);
                  return Text(
                    'Calling${'.' * dots}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                },
              ),
              Spacer(),
              GestureDetector(
                onTap: widget.onHangup,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.brandPink,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brandPink.withValues(alpha: 0.55),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(LucideIcons.phoneOff, color: Colors.white, size: 28),
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Tap to end',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 12, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 32),
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _DialerRingPainter extends CustomPainter {
  final double progress;
  _DialerRingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const innerRadius = 76.0;
    final maxRadius = size.width / 2;
    for (int i = 0; i < 3; i++) {
      final t = (progress + i / 3.0) % 1.0;
      final r = innerRadius + (maxRadius - innerRadius) * t;
      final alpha = (1.0 - t).clamp(0.0, 1.0) * 0.55;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Color(0xFFFF3D8C).withValues(alpha: alpha);
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DialerRingPainter old) => old.progress != progress;
}

class _ErrorCallShell extends StatelessWidget {
  final String message;
  final VoidCallback onClose;
  const _ErrorCallShell({required this.message, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.brandDark,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Icon(LucideIcons.phoneOff, color: Colors.white, size: 40),
              ),
              SizedBox(height: 20),
              Text(
                'Call unavailable',
                style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
              ),
              SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 14, height: 1.4),
              ),
              Spacer(),
              SizedBox(
                width: 220,
                child: AmoraLivPillButton(
                  label: 'Close',
                  color: AppColors.brandPink,
                  onPressed: onClose,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

