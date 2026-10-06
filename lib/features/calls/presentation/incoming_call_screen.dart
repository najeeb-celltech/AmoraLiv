import 'dart:async';

import 'package:appwrite/appwrite.dart' hide Permission;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/di/injector.dart';
import '../../../core/env/app_env.dart';
import '../../../core/theme/app_theme.dart';
import '../data/active_call_store.dart';
import '../data/call_notification_service.dart';
import '../data/callkit_service.dart';
import '../data/call_ringtone.dart';
import 'calls_providers.dart';
import 'zego_call_view.dart';

/// Presented when a girl receives an incoming call push. She can accept or decline.
class IncomingCallScreen extends ConsumerStatefulWidget {
  final String callId;
  final String roomId;
  final String kind;
  final String callerName;
  final String token;
  final int appId;
  final String zegoUserId;

  const IncomingCallScreen({
    super.key,
    required this.callId,
    required this.roomId,
    required this.kind,
    required this.callerName,
    required this.token,
    required this.appId,
    required this.zegoUserId,
  });

  @override
  ConsumerState<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends ConsumerState<IncomingCallScreen>
    with SingleTickerProviderStateMixin {
  bool _joining = false;
  bool _closed = false;
  late final AnimationController _pulse;
  RealtimeSubscription? _callSub;
  Timer? _ringTimeout;
  Timer? _statusPoll;

  @override
  void initState() {
    super.initState();
    ActiveCallStore.instance.enter(widget.callId);
    _pulse = AnimationController(vsync: this, duration: Duration(milliseconds: 1600))..repeat();
    CallRingtone.start();
    // Dismiss any full-screen / heads-up notification once the in-app UI is up.
    CallNotificationService.instance.cancelIncomingCall();
    _listenForCancel();
    // Safety net: if the user never answers, auto-mark missed and close so the
    // screen never rings forever. Mirrors the caller's connection timeout.
    _ringTimeout = Timer(Duration(seconds: 45), () {
      if (!_joining) _autoClose(reason: 'no_answer');
    });
  }

  /// Pops the screen if the caller cancels / times out while we're still
  /// ringing. Realtime + FCM + poll — any one is enough to dismiss.
  void _listenForCancel() {
    try {
      _callSub = sl<AppwriteService>().realtime.subscribe([
        'databases.${AppEnv.databaseId}.collections.${AppEnv.callsCollection}.documents.${widget.callId}',
      ]);
      _callSub!.stream.listen((event) {
        if (_joining || _closed) return;
        final status = event.payload['status'] as String?;
        if (status == 'ended' || status == 'missed' || status == 'rejected') {
          _autoClose(reason: status ?? 'ended');
        }
      });
    } catch (_) {}

    ActiveCallStore.instance.remoteEndedCallId.addListener(_onRemoteEndedNotify);
    _statusPoll = Timer.periodic(Duration(seconds: 2), (_) async {
      if (_joining || _closed) return;
      try {
        final doc = await sl<AppwriteService>().databases.getDocument(
          databaseId: AppEnv.databaseId,
          collectionId: AppEnv.callsCollection,
          documentId: widget.callId,
        );
        final status = doc.data['status'] as String?;
        if (status == 'ended' || status == 'missed' || status == 'rejected') {
          _autoClose(reason: status ?? 'ended');
        }
      } catch (_) {}
    });
  }

  void _onRemoteEndedNotify() {
    final endedId = ActiveCallStore.instance.remoteEndedCallId.value;
    if (_joining || _closed) return;
    if (endedId != null && endedId == widget.callId) {
      _autoClose(reason: 'ended');
    }
  }

  void _autoClose({required String reason}) {
    if (_closed) return;
    _closed = true;
    _ringTimeout?.cancel();
    _statusPoll?.cancel();
    ActiveCallStore.instance.remoteEndedCallId.removeListener(_onRemoteEndedNotify);
    CallRingtone.stop();
    CallNotificationService.instance.cancelIncomingCall();
    unawaited(CallkitService.instance.end(widget.callId));
    // Always clear the server ringing/active doc. Silent UI dismiss without
    // stopCall is what left callees permanently "busy" for later invites.
    unawaited(() async {
      try {
        await ref
            .read(callsRepositoryProvider)
            .stopCall(widget.callId, endReason: reason);
      } catch (_) {}
    }());
    if (mounted) Navigator.of(context, rootNavigator: true).maybePop();
  }

  @override
  void dispose() {
    ActiveCallStore.instance.leave(widget.callId);
    ActiveCallStore.instance.remoteEndedCallId.removeListener(_onRemoteEndedNotify);
    _ringTimeout?.cancel();
    _statusPoll?.cancel();
    _callSub?.close();
    CallRingtone.stop();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _accept() async {
    if (_joining || _closed) return;
    _ringTimeout?.cancel();
    await CallRingtone.stop();
    setState(() => _joining = true);
    final needed = widget.kind == 'video'
        ? [Permission.microphone, Permission.camera]
        : [Permission.microphone];
    final statuses = await needed.request();
    if (statuses.values.any((s) => !s.isGranted)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Please grant mic/camera to accept.')));
      }
      // Leaving the call ringing after deny blocks all future invites.
      _autoClose(reason: 'permission_denied');
      return;
    }
    try {
      await ref.read(callsRepositoryProvider).acceptCall(widget.callId);
    } catch (e) {
      // Already active (e.g. CallKit accepted first) — still join the room.
      // Only abort when the call was cancelled / ended.
      final msg = e.toString().toLowerCase();
      final stillJoin = msg.contains('not ringing') || msg.contains('409');
      if (!stillJoin) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.toString())));
          setState(() => _joining = false);
        }
        return;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => ZegoCallView(
        callId: widget.callId,
        roomId: widget.roomId,
        token: widget.token,
        appId: widget.appId,
        zegoUserId: widget.zegoUserId,
        kind: widget.kind,
        remoteName: widget.callerName,
        isCaller: false,
      ),
    ));
  }

  void _decline() {
    if (_closed) return;
    _closed = true;
    _ringTimeout?.cancel();
    CallRingtone.stop();
    CallNotificationService.instance.cancelIncomingCall();
    unawaited(CallkitService.instance.end(widget.callId));
    // Pop the UI FIRST so the user is never stuck if the server round-trip
    // fails or is slow. Server cleanup is best-effort.
    if (mounted) Navigator.of(context, rootNavigator: true).maybePop();
    unawaited(() async {
      try {
        await ref
            .read(callsRepositoryProvider)
            .stopCall(widget.callId, endReason: 'rejected');
      } catch (_) {}
    }());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.brandDark,
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1a1442), AppColors.brandDark],
            ),
          ),
          child: Column(
            children: [
              SizedBox(height: 20),
              Image.asset(
                'assets/branding/amoraliv_logo.png',
                height: 28,
                fit: BoxFit.contain,
              ),
              SizedBox(height: 14),
              Text(
                'INCOMING ${widget.kind == 'video' ? 'VIDEO' : 'VOICE'} CALL',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  color: Colors.white.withValues(alpha: 0.55),
                  fontSize: 12,
                  letterSpacing: 2.0,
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
                        painter: _IncomingRingPainter(progress: _pulse.value),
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
                            color: AppColors.brandCyan.withValues(alpha: 0.45),
                            blurRadius: 42,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.brandNight,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          widget.callerName.trim().isEmpty
                              ? '?'
                              : widget.callerName.trim().characters.first.toUpperCase(),
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            color: Colors.white,
                            fontSize: 60,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 28),
              Text(
                widget.callerName,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              SizedBox(height: 10),
              AnimatedBuilder(
                animation: _pulse,
                builder: (_, _) {
                  final dots = (1 + (_pulse.value * 3).floor()).clamp(1, 3);
                  return Text(
                    'AmoraLiv is ringing${'.' * dots}',
                    style: TextStyle(
                      fontFamily: 'DM Sans',
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  );
                },
              ),
              Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _bigButton(
                    icon: LucideIcons.phoneOff,
                    label: 'Decline',
                    color: AppColors.brandPink,
                    onTap: _joining ? null : _decline,
                  ),
                  _bigButton(
                    icon: LucideIcons.phone,
                    label: 'Answer',
                    color: AppColors.brandCyan,
                    onTap: _joining ? null : _accept,
                    loading: _joining,
                  ),
                ],
              ),
              SizedBox(height: 44),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bigButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback? onTap,
    bool loading = false,
  }) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.4),
                  blurRadius: 22,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: loading
                ? Center(
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.6,
                    ),
                  )
                : Icon(icon, color: Colors.white, size: 30),
          ),
        ),
        SizedBox(height: 10),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'DM Sans',
            color: Colors.white.withValues(alpha: 0.85),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _IncomingRingPainter extends CustomPainter {
  final double progress;
  _IncomingRingPainter({required this.progress});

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
        ..color = AppColors.brandCyan.withValues(alpha: alpha);
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _IncomingRingPainter old) => old.progress != progress;
}
