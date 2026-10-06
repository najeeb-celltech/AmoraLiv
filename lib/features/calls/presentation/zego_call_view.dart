import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:zego_express_engine/zego_express_engine.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/di/injector.dart';
import '../../../core/env/app_env.dart';
import '../../../core/theme/app_theme.dart';
import '../data/active_call_store.dart';
import '../data/call_ringtone.dart';
import '../data/callkit_service.dart';
import '../data/calls_repository.dart';
import 'calls_providers.dart';

/// The actual RTC screen. Handles ZEGO engine lifecycle, mic/speaker/camera
/// controls, remote-view canvas, and the per-minute charge heartbeat.
class ZegoCallView extends ConsumerStatefulWidget {
  final String callId;
  final String roomId;
  final String token;
  final int appId;
  /// Must match the user_id inside [token] (from zego-token / call-session).
  final String zegoUserId;
  final String kind; // audio | video
  final String remoteName;
  final bool isCaller;

  const ZegoCallView({
    super.key,
    required this.callId,
    required this.roomId,
    required this.token,
    required this.appId,
    required this.zegoUserId,
    required this.kind,
    required this.remoteName,
    required this.isCaller,
  });

  @override
  ConsumerState<ZegoCallView> createState() => _ZegoCallViewState();
}

class _ZegoCallViewState extends ConsumerState<ZegoCallView>
    with SingleTickerProviderStateMixin {
  static const _connectionTimeout = Duration(seconds: 45);

  bool _initialised = false;
  bool _connected = false;
  bool _muted = false;
  // Earpiece by default — loudspeaker only when the user toggles it on.
  bool _speaker = false;
  bool _cameraOn = true;
  bool _cameraFront = true;
  int _remoteViewId = -1;
  String? _remoteStreamId;
  bool _remoteJoined = false;
  DateTime? _startedAt;
  Timer? _heartbeat;
  Timer? _elapsedTicker;
  Timer? _timeout;
  Timer? _peerLeaveDebounce;
  Timer? _statusPoll;
  Duration _elapsed = Duration.zero;
  bool _ending = false;
  bool _dismissed = false;
  String? _myAuthId;
  RealtimeSubscription? _callSub;
  late final AnimationController _pulse;

  // Prefer the exact userId the token was minted for. Fall back to sanitized
  // Appwrite auth id so caller & callee stay distinct in the same room.
  String get _selfUserId {
    final fromToken = widget.zegoUserId.trim();
    if (fromToken.isNotEmpty) return fromToken;
    final id = _myAuthId ?? 'anon';
    final safe = id.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '');
    return safe.isEmpty ? 'anon' : safe;
  }

  String get _selfStreamId => 'stream_${_selfUserId}_${widget.roomId}';

  @override
  void initState() {
    super.initState();
    ActiveCallStore.instance.enter(widget.callId);
    _pulse = AnimationController(vsync: this, duration: Duration(milliseconds: 1600))
      ..repeat();
    _init();
  }

  Future<void> _init() async {
    // Watch the call document FIRST — independent of ZEGO — so the screen
    // always dismisses if the other party hangs up / cancels, even if the
    // media engine never comes up.
    _listenCallDoc();

    // Caller hears a ringback tone while waiting for the callee to answer.
    if (widget.isCaller) {
      unawaited(CallRingtone.startRingback());
    }

    try {
      // Resolve our Appwrite auth ID for a unique ZEGO user identity.
      _myAuthId = (await sl<AppwriteService>().account.get()).$id;
    } catch (_) {
      _myAuthId = 'anon_${DateTime.now().millisecondsSinceEpoch}';
    }

    if (widget.appId == 0) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Call config error (ZEGO appId). Reinstall the latest app.')),
        );
      }
      _endCall(reason: 'bad_app_id');
      return;
    }

    // App Sign must be the 64-char hex from ZEGO Console (baked via
    // --dart-define=ZEGO_APP_SIGN=...). Token auth is only a fallback.
    final appSign = AppEnv.zegoAppSign.trim().toLowerCase();
    final useAppSign = RegExp(r'^[0-9a-f]{64}$').hasMatch(appSign);
    final signHint = appSign.length >= 8
        ? '${appSign.substring(0, 4)}…${appSign.substring(appSign.length - 4)}'
        : '(empty)';
    debugPrint(
      'ZEGO auth mode: ${useAppSign ? 'appSign' : 'token'} '
      'appId=${widget.appId} signLen=${appSign.length} sign=$signHint',
    );
    if (!useAppSign) {
      debugPrint(
        'ZEGO WARNING: App Sign missing/invalid (need 64 hex chars). '
        'Falling back to token auth. Rebuild with --dart-define=ZEGO_APP_SIGN=...',
      );
    }

    // Create engine. If this throws (e.g. a MissingPluginException from a
    // stale native build), fail fast with a clear message instead of leaving
    // the user stuck on an endless "Calling…" screen.
    try {
      // Prior failed Answer / stacked joins can leave a half-alive engine —
      // destroy first so createEngine doesn't throw "cannot be started".
      try {
        await ZegoExpressEngine.destroyEngine();
      } catch (_) {}
      await Future<void>.delayed(Duration(milliseconds: 120));

      final profile = ZegoEngineProfile(
        widget.appId,
        ZegoScenario.Default,
        appSign: useAppSign ? appSign : null,
        enablePlatformView: true,
      );
      await ZegoExpressEngine.createEngineWithProfile(profile);
      _initialised = true;
      debugPrint('ZEGO createEngine OK (auth=${useAppSign ? 'appSign' : 'token'})');
    } catch (e) {
      debugPrint('ZEGO createEngine failed: $e');
      // One more teardown + retry — common after Answer-from-notification races.
      try {
        await ZegoExpressEngine.destroyEngine();
        await Future<void>.delayed(Duration(milliseconds: 250));
        final profile = ZegoEngineProfile(
          widget.appId,
          ZegoScenario.Default,
          appSign: useAppSign ? appSign : null,
          enablePlatformView: true,
        );
        await ZegoExpressEngine.createEngineWithProfile(profile);
        _initialised = true;
        debugPrint('ZEGO createEngine OK on retry');
      } catch (e2) {
        debugPrint('ZEGO createEngine retry failed: $e2');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Call could not be started. Please try again.'),
            ),
          );
        }
        _endCall(reason: 'engine_init_failed');
        return;
      }
    }

    // Wire callbacks BEFORE joining
    ZegoExpressEngine.onRoomStreamUpdate = (roomID, updateType, streamList, extendedData) {
      if (_ending || roomID != widget.roomId) return;
      debugPrint('ZEGO stream update: $updateType count=${streamList.length} room=$roomID');
      if (updateType == ZegoUpdateType.Add) {
        _peerLeaveDebounce?.cancel();
        for (final s in streamList) {
          if (s.streamID == _selfStreamId) continue;
          if (mounted) setState(() => _remoteStreamId = s.streamID);
          _playRemote(s.streamID);
        }
      } else if (updateType == ZegoUpdateType.Delete) {
        for (final s in streamList) {
          if (s.streamID == _remoteStreamId) {
            if (mounted) setState(() => _remoteStreamId = null);
            ZegoExpressEngine.instance.stopPlayingStream(s.streamID);
            _maybeSchedulePeerLeave();
          }
        }
      }
    };

    // The room member list is the most reliable "the other person is here"
    // signal — it fires even if their media stream hasn't negotiated yet, so
    // we start the connected timer from here (not only from stream-add).
    ZegoExpressEngine.onRoomUserUpdate = (roomID, updateType, userList) {
      if (_ending || roomID != widget.roomId) return;
      debugPrint('ZEGO user update: $updateType count=${userList.length} room=$roomID');
      final others =
          userList.where((u) => u.userID != _selfUserId).toList();
      if (others.isEmpty) return;
      if (updateType == ZegoUpdateType.Add) {
        _remoteJoined = true;
        _peerLeaveDebounce?.cancel();
        _markConnected();
      } else if (updateType == ZegoUpdateType.Delete) {
        _remoteJoined = false;
        _maybeSchedulePeerLeave();
      }
    };

    ZegoExpressEngine.onRoomStateChanged = (roomID, reason, errorCode, extendedData) {
      if (_ending || roomID != widget.roomId) return;
      debugPrint('ZEGO room state: $reason error=$errorCode room=$roomID');
      if (reason == ZegoRoomStateChangedReason.Logined) {
        _startPublishing();
      } else if (reason == ZegoRoomStateChangedReason.KickOut ||
          reason == ZegoRoomStateChangedReason.LoginFailed ||
          reason == ZegoRoomStateChangedReason.ReconnectFailed) {
        _endCall(reason: 'zego_error_$errorCode');
      }
    };

    ZegoExpressEngine.onPublisherStateUpdate = (streamID, state, errorCode, extendedData) {
      debugPrint('ZEGO publisher state: $state error=$errorCode stream=$streamID');
    };

    // Login to room. With App Sign auth the token is empty; with token auth we
    // pass the server-minted token. isUserStatusNotify must stay true so
    // onRoomUserUpdate fires (that's what starts our connected timer).
    final user = ZegoUser(_selfUserId, _selfUserId);
    final config = ZegoRoomConfig(0, true, useAppSign ? '' : widget.token);
    var login = await ZegoExpressEngine.instance.loginRoom(
      widget.roomId,
      user,
      config: config,
    );
    // 1002001 = already in a room (often from a raced Answer double-push).
    // Logout everything, then retry once before giving up.
    if (login.errorCode == 1002001) {
      debugPrint('ZEGO loginRoom 1002001 — logout + retry for room=${widget.roomId}');
      try {
        await ZegoExpressEngine.instance.logoutRoom();
      } catch (_) {}
      try {
        await ZegoExpressEngine.instance.logoutRoom(widget.roomId);
      } catch (_) {}
      await Future<void>.delayed(Duration(milliseconds: 200));
      login = await ZegoExpressEngine.instance.loginRoom(
        widget.roomId,
        user,
        config: config,
      );
    }
    if (login.errorCode != 0) {
      debugPrint('ZEGO loginRoom failed: ${login.errorCode} user=$_selfUserId room=${widget.roomId}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not join call (${login.errorCode}). Try again.')),
        );
      }
      await _endCall(reason: 'zego_login_${login.errorCode}');
      return;
    }

    // Default to earpiece (not loudspeaker).
    await ZegoExpressEngine.instance.setAudioRouteToSpeaker(false);
    await ZegoExpressEngine.instance.muteMicrophone(false);

    if (widget.kind == 'video') {
      await ZegoExpressEngine.instance.enableCamera(true);
    } else {
      await ZegoExpressEngine.instance.enableCamera(false);
    }

    _timeout = Timer(_connectionTimeout, () {
      if (!_connected && mounted) {
        _endCall(reason: 'no_answer');
      }
    });

    if (mounted) setState(() {});
  }

  /// Watch the Appwrite call document so either side ending the call dismisses
  /// the other party's UI cleanly (instead of leaving a frozen "Calling…"
  /// screen). Uses three independent channels because Realtime alone is flaky:
  ///  1. Realtime subscription
  ///  2. FCM `call_ended` via [ActiveCallStore.remoteEndedCallId]
  ///  3. Polling the call document every 2s
  void _listenCallDoc() {
    try {
      _callSub = sl<AppwriteService>().realtime.subscribe([
        'databases.${AppEnv.databaseId}.collections.${AppEnv.callsCollection}.documents.${widget.callId}',
      ]);
      _callSub!.stream.listen((event) {
        if (_ending) return;
        final status = event.payload['status'] as String?;
        if (status == 'ended' || status == 'missed' || status == 'rejected') {
          _endCall(reason: 'remote_ended');
        }
      });
    } catch (_) {}

    ActiveCallStore.instance.remoteEndedCallId.addListener(_onRemoteEndedNotify);

    _statusPoll?.cancel();
    _statusPoll = Timer.periodic(Duration(seconds: 2), (_) => _pollCallStatus());
  }

  void _onRemoteEndedNotify() {
    final endedId = ActiveCallStore.instance.remoteEndedCallId.value;
    if (_ending) return;
    if (endedId != null && endedId == widget.callId) {
      _endCall(reason: 'remote_ended');
    }
  }

  Future<void> _pollCallStatus() async {
    if (_ending) return;
    try {
      final doc = await sl<AppwriteService>().databases.getDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.callsCollection,
        documentId: widget.callId,
      );
      final status = doc.data['status'] as String?;
      if (status == 'ended' || status == 'missed' || status == 'rejected') {
        _endCall(reason: 'remote_ended');
      }
    } catch (_) {}
  }

  Future<void> _startPublishing() async {
    try {
      await ZegoExpressEngine.instance.muteMicrophone(false);
      await ZegoExpressEngine.instance.startPublishingStream(_selfStreamId);
    } catch (e) {
      debugPrint('ZEGO publish failed: $e');
    }
  }

  Future<void> _playRemote(String streamID) async {
    // Ensure a remote canvas exists for video calls
    if (widget.kind == 'video' && _remoteViewId != -1) {
      await ZegoExpressEngine.instance.startPlayingStream(
        streamID,
        canvas: ZegoCanvas(_remoteViewId, viewMode: ZegoViewMode.AspectFill),
      );
    } else {
      await ZegoExpressEngine.instance.startPlayingStream(streamID);
    }
    _markConnected();
  }

  /// Idempotent — the call is considered connected as soon as the other party
  /// is in the room (user-join) OR their stream arrives, whichever is first.
  void _markConnected() {
    if (_connected || _ending) return;
    // Stop the caller's ringback — the callee has joined.
    unawaited(CallRingtone.stop());
    if (mounted) {
      setState(() {
        _connected = true;
        _startedAt = DateTime.now();
      });
    } else {
      _connected = true;
      _startedAt = DateTime.now();
    }
    _timeout?.cancel();
    _startHeartbeat();
    _startElapsedTicker();
  }

  /// Debounced hang-up when the peer's stream/user disappears — brief network
  /// flaps shouldn't kill the call, but a real leave should end it.
  void _maybeSchedulePeerLeave() {
    _peerLeaveDebounce?.cancel();
    _peerLeaveDebounce = Timer(Duration(seconds: 4), () {
      if (_ending || !mounted) return;
      if (!_remoteJoined && _remoteStreamId == null) {
        _endCall(reason: 'peer_left');
      }
    });
  }

  void _startHeartbeat() {
    // Server charges one full minute per heartbeat — fire every 60s, not 30s
    // (30s was draining coins twice as fast and ending calls mid-timer).
    _heartbeat?.cancel();
    _heartbeat = Timer.periodic(Duration(seconds: 60), (_) async {
      if (_ending) return;
      try {
        final ok = await ref.read(callsRepositoryProvider).heartbeat(widget.callId);
        if (!ok && mounted && !_ending) {
          _endCall(reason: 'insufficient_coins');
        }
      } catch (_) {}
    });
  }

  void _startElapsedTicker() {
    _elapsedTicker?.cancel();
    _elapsedTicker = Timer.periodic(Duration(seconds: 1), (_) {
      if (_startedAt == null) return;
      if (mounted) {
        setState(() => _elapsed = DateTime.now().difference(_startedAt!));
      }
    });
  }

  Future<void> _endCall({String reason = 'user_hangup'}) async {
    // Always try to dismiss even if teardown already started — otherwise a
    // failed join can set _ending=true without popping, and hangup becomes a
    // no-op that traps the user on this screen.
    _dismissUi();

    if (_ending) return;
    _ending = true;
    _heartbeat?.cancel();
    _elapsedTicker?.cancel();
    _timeout?.cancel();
    _peerLeaveDebounce?.cancel();
    _statusPoll?.cancel();
    _statusPoll = null;
    ActiveCallStore.instance.remoteEndedCallId.removeListener(_onRemoteEndedNotify);
    _callSub?.close();
    _callSub = null;

    unawaited(CallRingtone.stop());
    unawaited(CallkitService.instance.end(widget.callId));

    // Don't call stopCall again if we already know the remote ended it —
    // that just races status updates.
    if (reason != 'remote_ended') {
      unawaited(() async {
        try {
          await ref
              .read(callsRepositoryProvider)
              .stopCall(widget.callId, endReason: reason);
        } catch (_) {}
      }());
    }

    // Best-effort ZEGO teardown (never block the UI thread).
    unawaited(_teardownZego());
  }

  void _dismissUi() {
    if (_dismissed || !mounted) return;
    _dismissed = true;
    final nav = Navigator.of(context, rootNavigator: true);
    if (nav.canPop()) {
      nav.pop();
    }
  }

  Future<void> _teardownZego() async {
    try {
      if (_remoteStreamId != null) {
        await ZegoExpressEngine.instance.stopPlayingStream(_remoteStreamId!);
      }
    } catch (_) {}
    try {
      await ZegoExpressEngine.instance.stopPublishingStream();
    } catch (_) {}
    try {
      await ZegoExpressEngine.instance.logoutRoom(widget.roomId);
    } catch (_) {}
    try {
      if (_initialised) {
        await ZegoExpressEngine.destroyEngine();
        _initialised = false;
      }
    } catch (_) {}
  }

  Future<void> _toggleMute() async {
    setState(() => _muted = !_muted);
    await ZegoExpressEngine.instance.muteMicrophone(_muted);
  }

  Future<void> _toggleSpeaker() async {
    setState(() => _speaker = !_speaker);
    await ZegoExpressEngine.instance.setAudioRouteToSpeaker(_speaker);
  }

  Future<void> _toggleCamera() async {
    setState(() => _cameraOn = !_cameraOn);
    await ZegoExpressEngine.instance.enableCamera(_cameraOn);
  }

  Future<void> _flipCamera() async {
    setState(() => _cameraFront = !_cameraFront);
    await ZegoExpressEngine.instance.useFrontCamera(_cameraFront);
  }

  @override
  void dispose() {
    ActiveCallStore.instance.leave(widget.callId);
    ActiveCallStore.instance.remoteEndedCallId.removeListener(_onRemoteEndedNotify);
    _pulse.dispose();
    _heartbeat?.cancel();
    _elapsedTicker?.cancel();
    _timeout?.cancel();
    _peerLeaveDebounce?.cancel();
    _statusPoll?.cancel();
    _callSub?.close();
    unawaited(CallRingtone.stop());
    // If the user swiped away without going through _endCall, still tear down
    // ZEGO and clear the server call so neither party stays busy/ringing.
    if (!_ending) {
      if (_initialised) unawaited(_teardownZego());
      unawaited(() async {
        try {
          await sl<CallsRepository>()
              .stopCall(widget.callId, endReason: 'user_hangup');
        } catch (_) {}
      }());
    }
    super.dispose();
  }

  String get _elapsedStr {
    final m = _elapsed.inMinutes.toString().padLeft(2, '0');
    final s = (_elapsed.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isVideo = widget.kind == 'video';
    final size = MediaQuery.sizeOf(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _endCall();
      },
      child: Scaffold(
        backgroundColor: AppColors.brandDark,
        body: SizedBox(
          width: size.width,
          height: size.height,
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              if (isVideo) _videoLayer() else _audioLayer(),
              _controlsOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _videoLayer() {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Remote (main)
        _remoteStreamId != null
            ? ZegoView(
                onViewCreated: (id) {
                  _remoteViewId = id;
                  if (_remoteStreamId != null) _playRemote(_remoteStreamId!);
                },
              )
            : _identityLayer(),
        // Local preview
        Positioned(
          top: 16,
          right: 16,
          child: Container(
            width: 110,
            height: 160,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              color: context.amoraliv.ink,
              border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: _cameraOn
                ? ZegoView(
                    onViewCreated: (id) {
                      ZegoExpressEngine.instance.startPreview(
                        canvas: ZegoCanvas(id, viewMode: ZegoViewMode.AspectFill),
                      );
                    },
                  )
                : Container(
                    color: context.amoraliv.ink,
                    alignment: Alignment.center,
                    child: Icon(LucideIcons.videoOff, color: Colors.white, size: 24),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _audioLayer() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1a1442), AppColors.brandDark],
        ),
      ),
      child: SafeArea(child: _identityLayer()),
    );
  }

  Widget _identityLayer() {
    return SizedBox.expand(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(height: 8),
            Text(
              widget.kind == 'video' ? 'VIDEO CALL' : 'VOICE CALL',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.55),
                fontSize: 12,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w800,
              ),
            ),
            Spacer(),
            SizedBox(
              width: 280,
              height: 280,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (!_connected)
                    AnimatedBuilder(
                      animation: _pulse,
                      builder: (_, _) => CustomPaint(
                        size: Size(280, 280),
                        painter: _RingPainter(progress: _pulse.value),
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
                        widget.remoteName.trim().isEmpty ? '?' : widget.remoteName.trim().characters.first.toUpperCase(),
                        style: TextStyle(color: Colors.white, fontSize: 60, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 28),
            Text(
              widget.remoteName,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.4,
              ),
            ),
            SizedBox(height: 12),
            // Shrink-wrap — never stretch to full width.
            Center(child: _statusPill()),
            Spacer(),
            // Leaves room for the bottom control bar which is positioned at
            // the bottom of the Stack via _controlsOverlay.
            SizedBox(height: 120),
          ],
        ),
      ),
    );
  }

  Widget _controlsOverlay() {
    final isVideo = widget.kind == 'video';
    final secondaryControls = <Widget>[
      _ctrl(
        icon: _muted ? LucideIcons.micOff : LucideIcons.mic,
        label: _muted ? 'Unmute' : 'Mute',
        active: _muted,
        activeColor: AppColors.brandPink,
        onTap: _toggleMute,
      ),
      if (isVideo) ...[
        _ctrl(
          icon: _cameraOn ? LucideIcons.video : LucideIcons.videoOff,
          label: _cameraOn ? 'Camera' : 'Camera off',
          active: !_cameraOn,
          activeColor: AppColors.brandPink,
          onTap: _toggleCamera,
        ),
        _ctrl(
          icon: LucideIcons.switchCamera,
          label: 'Flip',
          active: false,
          onTap: _flipCamera,
        ),
      ]       else
        _ctrl(
          // Always a "Speaker" control — highlighted when loudspeaker is ON.
          icon: LucideIcons.volume2,
          label: _speaker ? 'Speaker on' : 'Speaker',
          active: _speaker,
          activeColor: AppColors.brandCyan,
          onTap: _toggleSpeaker,
        ),
    ];

    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: secondaryControls,
              ),
              SizedBox(height: 22),
              // Hangup — large, centred, always tappable.
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _endCall,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppColors.brandPink,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brandPink.withValues(alpha: 0.55),
                        blurRadius: 26,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(LucideIcons.phoneOff, color: Colors.white, size: 30),
                ),
              ),
              SizedBox(height: 10),
              Text(
                _connected ? 'End call' : 'Cancel',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusPill() {
    final label = _connected
        ? _elapsedStr
        : (widget.isCaller ? 'Calling…' : 'Connecting…');
    final color = _connected ? AppColors.brandCyan : AppColors.brandPink;
    return IntrinsicWidth(
      child: Container(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_connected)
            Container(
              width: 8, height: 8,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.brandCyan),
            )
          else
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) => Container(
                width: 8, height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.4 + 0.6 * (1 - _pulse.value)),
                ),
              ),
            ),
          SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.3),
          ),
        ],
      ),
      ),
    );
  }

  Widget _ctrl({
    required IconData icon,
    required String label,
    required bool active,
    Color activeColor = Colors.white,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: active
                  ? activeColor.withValues(alpha: 0.28)
                  : Colors.white.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
        SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.75),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Thin wrapper around `ZegoExpressEngine.instance.createCanvasView` so we
/// can grab the view ID and pass it to `ZegoCanvas`.
class ZegoView extends StatefulWidget {
  final ValueChanged<int> onViewCreated;
  const ZegoView({super.key, required this.onViewCreated});

  @override
  State<ZegoView> createState() => _ZegoViewState();
}

class _ZegoViewState extends State<ZegoView> {
  Widget? _child;
  int? _viewId;

  @override
  void initState() {
    super.initState();
    _create();
  }

  Future<void> _create() async {
    final w = await ZegoExpressEngine.instance.createCanvasView((id) {
      _viewId = id;
      widget.onViewCreated(id);
    });
    if (mounted) setState(() => _child = w);
  }

  @override
  void dispose() {
    if (_viewId != null) {
      ZegoExpressEngine.instance.destroyCanvasView(_viewId!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _child ?? SizedBox.shrink();
}

/// Draws 3 concentric pulsing rings radiating outward, like a phone dialer.
class _RingPainter extends CustomPainter {
  final double progress;
  _RingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const innerRadius = 70.0;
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
  bool shouldRepaint(covariant _RingPainter old) => old.progress != progress;
}
