import 'dart:async';
import 'dart:io';
import 'package:appwrite/models.dart' as models;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/widgets/tap_bounce.dart';
import '../../../main.dart' show navigatorKey;
import '../../profile/data/profile_repository.dart';
import '../data/live_repository.dart';
import 'package:zego_express_engine/zego_express_engine.dart';
import '../../../core/di/injector.dart';
import '../../calls/data/calls_repository.dart' show sanitizeZegoUserId;
import 'live_room_screen.dart';
import 'live_swipe_screen.dart';
import 'pip_permission_service.dart';

/// Shared route observer so active full-screen live screens disable native
/// Picture-in-Picture whenever a non-live screen (such as a creator profile
/// or post/video viewer) is pushed on top of them, and restore PiP eligibility
/// when returning directly to the live stream.
final RouteObserver<ModalRoute<dynamic>> livePipRouteObserver =
    RouteObserver<ModalRoute<dynamic>>();

/// Global manager for Tango-style floating Picture-in-Picture live mini player.
class LiveMiniPlayerService {
  LiveMiniPlayerService._();
  static final LiveMiniPlayerService instance = LiveMiniPlayerService._();

  OverlayEntry? _overlayEntry;
  LiveRoom? _currentRoom;
  List<LiveRoom> _rooms = [];
  int _currentIndex = 0;

  LiveRoom? _activeRoom;
  List<LiveRoom> _activeRooms = [];
  int _activeCurrentIndex = 0;
  bool _isHost = false;
  LiveHostSessionCache? savedHostSession;

  int _pipSuppressionCount = 0;
  final Set<Object> _registeredLiveRouteTokens = <Object>{};
  final Set<Object> _foregroundLiveRouteTokens = <Object>{};

  bool get isShowing => _overlayEntry != null;
  LiveRoom? get currentRoom => _currentRoom;
  LiveRoom? get activeRoom => _activeRoom ?? _currentRoom;
  List<LiveRoom> get activeRooms => _activeRooms.isNotEmpty ? _activeRooms : _rooms;
  int get activeCurrentIndex => _activeCurrentIndex;
  bool get hasActiveLiveStream => activeRoom != null;
  bool get isHost => _isHost;
  bool get isPipSuppressed => _pipSuppressionCount > 0;

  /// Native Android PiP is eligible ONLY when the user is actively watching or
  /// hosting a live stream (either foreground full-screen live route or active
  /// floating live mini player) and NOT exploring non-live content such as a
  /// creator's posts/videos.
  bool get isNativePipEligible {
    if (isPipSuppressed) return false;
    if (isShowing && _currentRoom != null) return true;
    if (_activeRoom == null) return false;
    if (_registeredLiveRouteTokens.isNotEmpty) {
      return _foregroundLiveRouteTokens.isNotEmpty;
    }
    return true;
  }

  void pushPipSuppression() {
    _pipSuppressionCount++;
    PipPermissionService.updateNativePipState();
  }

  void popPipSuppression() {
    if (_pipSuppressionCount > 0) {
      _pipSuppressionCount--;
    }
    PipPermissionService.updateNativePipState();
  }

  void setLiveRouteState(
    Object token, {
    required bool mounted,
    required bool isForeground,
  }) {
    if (mounted) {
      _registeredLiveRouteTokens.add(token);
      if (isForeground) {
        _foregroundLiveRouteTokens.add(token);
      } else {
        _foregroundLiveRouteTokens.remove(token);
      }
    } else {
      _registeredLiveRouteTokens.remove(token);
      _foregroundLiveRouteTokens.remove(token);
    }
    PipPermissionService.updateNativePipState();
  }

  void registerActiveLiveStream({
    required LiveRoom room,
    List<LiveRoom>? rooms,
    int currentIndex = 0,
  }) {
    _activeRoom = room;
    _activeRooms = (rooms != null && rooms.isNotEmpty) ? rooms : [room];
    _activeCurrentIndex = currentIndex.clamp(0, _activeRooms.length - 1);
    PipPermissionService.updateNativePipState();
  }

  void unregisterActiveLiveStream() {
    if (!isShowing) {
      _activeRoom = null;
      _activeRooms = [];
      _activeCurrentIndex = 0;
      savedHostSession = null;
      PipPermissionService.updateNativePipState();
    }
  }

  void _removeExistingOverlay() {
    try {
      if (_overlayEntry != null) {
        _overlayEntry?.remove();
      }
    } catch (_) {}
    _overlayEntry = null;
  }

  Future<void> showMiniPlayer({
    required BuildContext context,
    required LiveRoom room,
    List<LiveRoom>? rooms,
    int currentIndex = 0,
    bool isHost = false,
    bool popCurrentRoute = true,
    bool force = false,
  }) async {
    if (isPipSuppressed) {
      if (popCurrentRoute && context.mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      return;
    }
    if (!force) {
      final isPipOn = await PipPermissionService.isPipModeEnabled();
      if (!isPipOn) {
        // Picture-in-Picture mode is OFF: the mini player must not work!
        close();
        if (popCurrentRoute && context.mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
        return;
      }
    }

    _isHost = isHost;
    _currentRoom = room;
    _rooms = (rooms != null && rooms.isNotEmpty) ? rooms : [room];
    _currentIndex = currentIndex.clamp(0, _rooms.length - 1);

    _activeRoom = room;
    _activeRooms = _rooms;
    _activeCurrentIndex = _currentIndex;

    if (!context.mounted) return;
    _showOverlay(context: context);
    PipPermissionService.updateNativePipState();

    // Pop the current full-screen live view if requested
    if (popCurrentRoute && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _showOverlay({BuildContext? context}) {
    _removeExistingOverlay();

    final overlayState = navigatorKey.currentState?.overlay ??
        (context != null ? Overlay.maybeOf(context) : null);
    if (overlayState == null || _currentRoom == null) return;

    final initialRoom = _currentRoom!;
    _overlayEntry = OverlayEntry(
      builder: (ctx) => LiveFloatingMiniPlayer(
        room: _currentRoom ?? initialRoom,
        isHost: _isHost,
        onMaximize: maximize,
        onClose: close,
      ),
    );

    overlayState.insert(_overlayEntry!);
  }

  void maximize() {
    final room = _currentRoom ?? _activeRoom;
    final rooms = List<LiveRoom>.from(_rooms.isNotEmpty ? _rooms : _activeRooms);
    final index = _currentIndex;
    final wasHost = _isHost;

    _removeExistingOverlay();
    _currentRoom = null;
    _activeRoom = null;
    _rooms = [];
    _activeRooms = [];
    _activeCurrentIndex = 0;
    _isHost = false;
    PipPermissionService.updateNativePipState();

    if (room != null) {
      if (wasHost) {
        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => LiveRoomScreen(
              room: room,
              isHost: true,
              isResumingFromPip: true,
            ),
          ),
        );
      } else {
        navigatorKey.currentState?.push(
          MaterialPageRoute(
            builder: (_) => LiveSwipeScreen(
              rooms: rooms.isNotEmpty ? rooms : [room],
              initialIndex: index,
            ),
          ),
        );
      }
    }
  }

  void close() {
    if (_isHost && _currentRoom != null) {
      final hostRoom = _currentRoom!;
      try {
        if (sl.isRegistered<LiveRepository>()) {
          sl<LiveRepository>().endRoom(hostRoom.id);
        }
      } catch (_) {}
      try {
        ZegoExpressEngine.instance.stopPublishingStream();
        ZegoExpressEngine.instance.stopPreview();
        ZegoExpressEngine.instance.logoutRoom(hostRoom.zegoRoomId);
        ZegoExpressEngine.destroyEngine();
      } catch (_) {}
    }
    _removeExistingOverlay();
    _currentRoom = null;
    _activeRoom = null;
    _rooms = [];
    _activeRooms = [];
    _activeCurrentIndex = 0;
    _isHost = false;
    savedHostSession = null;
    PipPermissionService.updateNativePipState();
  }
}

/// Tango-style floating miniplayer widget with Dragging, Close icon, Maximize icon, and live playback.
class LiveFloatingMiniPlayer extends StatefulWidget {
  final LiveRoom room;
  final bool isHost;
  final VoidCallback onMaximize;
  final VoidCallback onClose;

  const LiveFloatingMiniPlayer({
    super.key,
    required this.room,
    this.isHost = false,
    required this.onMaximize,
    required this.onClose,
  });

  @override
  State<LiveFloatingMiniPlayer> createState() => _LiveFloatingMiniPlayerState();
}

class _LiveFloatingMiniPlayerState extends State<LiveFloatingMiniPlayer> {
  VideoPlayerController? _controller;
  bool _isVideoInitialized = false;
  bool _showControls = false;
  bool _isDragging = false;
  Timer? _hideControlsTimer;
  double? _x;
  double? _y;
  static const double _cardWidth = 140.0;
  static const double _cardHeight = 220.0;

  int? _zegoViewId;
  Widget? _zegoWidget;

  @override
  void initState() {
    super.initState();
    if (widget.isHost && sl.isRegistered<ProfileRepository>()) {
      sl<ProfileRepository>().addListener(_onMyProfileUpdated);
    }
    _fetchHostAvatarIfNeeded();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initMedia();
      }
    });
  }

  void _onMyProfileUpdated(models.Document? doc) {
    if (!mounted) return;
    final fileId = (doc?.data['avatarFileId'] as String?)?.trim() ?? '';
    setState(() {
      if (fileId.isNotEmpty) {
        _fetchedAvatar = fileId;
      }
    });
  }

  Future<void> _initMedia() async {
    if (widget.isHost) {
      try {
        final w = await ZegoExpressEngine.instance.createCanvasView((id) {
          _zegoViewId = id;
          ZegoExpressEngine.instance.startPreview(
            canvas: ZegoCanvas(id, viewMode: ZegoViewMode.AspectFill),
          );
        });
        if (mounted) {
          setState(() {
            _zegoWidget = w;
          });
        }
      } catch (e) {
        debugPrint('LiveFloatingMiniPlayer host preview error: $e');
      }
    } else {
      if (widget.room.zegoRoomId.isNotEmpty) {
        try {
          final hostStreamId = sanitizeZegoUserId(widget.room.hostId);
          final w = await ZegoExpressEngine.instance.createCanvasView((id) {
            _zegoViewId = id;
            ZegoExpressEngine.instance.startPlayingStream(
              hostStreamId,
              canvas: ZegoCanvas(id, viewMode: ZegoViewMode.AspectFill),
            );
          });
          if (mounted) {
            setState(() {
              _zegoWidget = w;
            });
          }
        } catch (e) {
          debugPrint('LiveFloatingMiniPlayer viewer play error: $e');
        }
      }
      await _initDemoVideo();
    }
  }

  Future<void> _initDemoVideo() async {
    try {
      final ctrl = VideoPlayerController.asset('assets/videos/live_demo.mp4');
      await ctrl.initialize();
      if (!mounted) {
        await ctrl.dispose();
        return;
      }
      ctrl.setLooping(true);
      ctrl.setVolume(0);
      await ctrl.play();
      if (mounted) {
        setState(() {
          _controller = ctrl;
          _isVideoInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('LiveFloatingMiniPlayer video init error: $e');
    }
  }

  void _onMiniPlayerTap() {
    if (!_showControls) {
      _showControlsOverlay();
    } else {
      _hideControlsTimer?.cancel();
      setState(() {
        _showControls = false;
      });
    }
  }

  void _showControlsOverlay() {
    _hideControlsTimer?.cancel();
    setState(() {
      _showControls = true;
    });
    _hideControlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() {
          _showControls = false;
        });
      }
    });
  }

  Future<void> _onSettingsTap() async {
    _hideControlsTimer?.cancel();
    setState(() {
      _showControls = false;
    });
    await PipPermissionService.openPipSettings();
  }

  @override
  void dispose() {
    if (widget.isHost && sl.isRegistered<ProfileRepository>()) {
      sl<ProfileRepository>().removeListener(_onMyProfileUpdated);
    }
    _hideControlsTimer?.cancel();
    _controller?.dispose();
    if (_zegoViewId != null) {
      try {
        if (widget.isHost) {
          ZegoExpressEngine.instance.stopPreview();
        } else {
          final hostStreamId = sanitizeZegoUserId(widget.room.hostId);
          ZegoExpressEngine.instance.stopPlayingStream(hostStreamId);
        }
        ZegoExpressEngine.instance.destroyCanvasView(_zegoViewId!);
      } catch (_) {}
      _zegoViewId = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);

    // Initial position: bottom right, floating above bottom navigation
    _x ??= size.width - _cardWidth - 16;
    _y ??= size.height - _cardHeight - 90 - padding.bottom;

    final String fallbackAsset = (widget.room.assetFallback != null && widget.room.assetFallback!.isNotEmpty)
        ? widget.room.assetFallback!
        : ((widget.room.avatarAsset != null && widget.room.avatarAsset!.isNotEmpty)
            ? widget.room.avatarAsset!
            : 'assets/images/live/explore_lake.jpg');

    return ValueListenableBuilder<bool>(
      valueListenable: PipPermissionService.isInNativePipMode,
      builder: (context, inNativePip, _) {
        if (inNativePip) {
          return Positioned.fill(
            child: Material(
              color: const Color(0xFF0B0A14),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _buildStreamVisual(fallbackAsset),
                  _buildBottomGradient(),
                  _buildBottomInfoPill(),
                ],
              ),
            ),
          );
        }

        return Positioned(
          left: _x,
          top: _y,
          child: GestureDetector(
            onPanStart: (_) => _isDragging = true,
            onPanUpdate: (details) {
              setState(() {
                _x = (_x! + details.delta.dx).clamp(8.0, size.width - _cardWidth - 8.0);
                _y = (_y! + details.delta.dy).clamp(padding.top + 8.0, size.height - _cardHeight - 20.0);
              });
            },
            onPanEnd: (_) {
              Future.delayed(const Duration(milliseconds: 150), () {
                if (mounted) _isDragging = false;
              });
            },
            onTap: () {
              if (_isDragging) return;
              _onMiniPlayerTap();
            },
            onDoubleTap: () {
              if (_isDragging) return;
              widget.onMaximize();
            },
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: _cardWidth,
                height: _cardHeight,
                decoration: BoxDecoration(
                  color: const Color(0xFF0B0A14),
                  borderRadius: BorderRadius.circular(2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.65),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildStreamVisual(fallbackAsset),
                      _buildBottomGradient(),
                      _buildBottomInfoPill(),
                      _buildControlsOverlay(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStreamVisual(String fallbackAsset) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Live stream background image (always visible as base so NEVER a black box)
        Image.asset(
          fallbackAsset,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Image.asset(
            'assets/images/live/explore_lake.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF14121F)),
          ),
        ),

        // 2. Real ZEGO live stream (Host camera preview or viewer remote stream)
        // IgnorePointer: the native ZEGO platform view otherwise swallows taps,
        // so the controls (settings / close / expand) could never be shown.
        if (_zegoWidget != null)
          Positioned.fill(child: IgnorePointer(child: _zegoWidget!))
        // 3. Fallback demo video stream (smoothly playing on top when ready)
        else if (_controller != null && _isVideoInitialized && _controller!.value.isInitialized)
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _controller!.value.size.width,
                height: _controller!.value.size.height,
                child: VideoPlayer(_controller!),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBottomGradient() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: 60,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black.withValues(alpha: 0.8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomInfoPill() {
    return Positioned(
      bottom: 8,
      left: 8,
      right: 8,
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 1.2),
            ),
            child: ClipOval(
              child: _buildAvatarImage(),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              widget.room.hostName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                shadows: [
                  Shadow(color: Colors.black, blurRadius: 4),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFFF2D55),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'LIVE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 7.5,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !_showControls,
        child: AnimatedOpacity(
          opacity: _showControls ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 220),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Scrim - tapping dismisses controls
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  _hideControlsTimer?.cancel();
                  setState(() {
                    _showControls = false;
                  });
                },
                child: Container(
                  color: Colors.black.withValues(alpha: 0.45),
                ),
              ),

              // Top Bar: Setting Icon (left) and Cross (Close) Icon (right)
              Positioned(
                top: 6,
                left: 6,
                right: 6,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Setting Icon
                    TapBounce(
                      onTap: _onSettingsTap,
                      child: const Padding(
                        padding: EdgeInsets.all(6.0),
                        child: Icon(
                          Icons.settings_outlined,
                          color: Colors.white,
                          size: 20,
                          shadows: [
                            Shadow(color: Colors.black, blurRadius: 8),
                            Shadow(color: Colors.black87, blurRadius: 3),
                          ],
                        ),
                      ),
                    ),

                    // Cross (Close) Icon
                    TapBounce(
                      onTap: widget.onClose,
                      child: const Padding(
                        padding: EdgeInsets.all(6.0),
                        child: Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                          size: 22,
                          shadows: [
                            Shadow(color: Colors.black, blurRadius: 8),
                            Shadow(color: Colors.black87, blurRadius: 3),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Center: Make Big Screen (Fullscreen / Maximize) Icon
              Center(
                child: TapBounce(
                  onTap: widget.onMaximize,
                  child: const Padding(
                    padding: EdgeInsets.all(10.0),
                    child: Icon(
                      Icons.fullscreen_rounded,
                      color: Colors.white,
                      size: 38,
                      shadows: [
                        Shadow(color: Colors.black, blurRadius: 10),
                        Shadow(color: Colors.black87, blurRadius: 4),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const List<String> _realProfileImages = [
    'assets/images/live/live_host_01.jpg',
    'assets/images/live/live_host_02.jpg',
    'assets/images/live/live_host_03.jpg',
    'assets/images/live/live_host_04.jpg',
    'assets/images/live/live_host_05.jpg',
    'assets/images/live/live_host_06.jpg',
    'assets/images/live/creator_media_01.jpg',
    'assets/images/live/creator_media_02.jpg',
    'assets/images/live/creator_media_03.jpg',
    'assets/images/live/creator_media_04.jpg',
    'assets/images/live/creator_media_05.jpg',
    'assets/images/live/creator_media_06.jpg',
  ];

  static String _realProfileImageFor(String seed) {
    if (seed.isEmpty) return _realProfileImages[0];
    final idx = seed.codeUnits.fold(0, (a, b) => a + b).abs() % _realProfileImages.length;
    return _realProfileImages[idx];
  }

  String? _fetchedAvatar;

  Future<void> _fetchHostAvatarIfNeeded() async {
    try {
      if (!sl.isRegistered<ProfileRepository>()) return;
      if (widget.isHost) {
        final doc = await sl<ProfileRepository>().loadMyProfile();
        if (doc != null && mounted) {
          final fileId = (doc.data['avatarFileId'] as String?)?.trim() ?? '';
          if (fileId.isNotEmpty && fileId != _fetchedAvatar) {
            setState(() {
              _fetchedAvatar = fileId;
            });
          }
        }
        return;
      }
      final hostKey = widget.room.hostId.trim();
      if (hostKey.isEmpty || hostKey == 'host') return;
      final doc = await sl<ProfileRepository>().profileFor(hostKey);
      if (doc != null && mounted) {
        final fileId = (doc.data['avatarFileId'] as String?)?.trim() ?? '';
        if (fileId.isNotEmpty && fileId != _fetchedAvatar) {
          setState(() {
            _fetchedAvatar = fileId;
          });
        }
      }
    } catch (_) {}
  }

  String _resolveAvatar() {
    if (widget.isHost) {
      if (sl.isRegistered<ProfileRepository>()) {
        final me = sl<ProfileRepository>().peekMine();
        final myFile = (me?.data['avatarFileId'] as String?)?.trim() ?? '';
        if (myFile.isNotEmpty) {
          return myFile == 'koala'
              ? 'assets/images/koala_profile_cover.jpg'
              : myFile;
        }
      }
      if (_fetchedAvatar != null && _fetchedAvatar!.isNotEmpty) {
        return _fetchedAvatar == 'koala'
            ? 'assets/images/koala_profile_cover.jpg'
            : _fetchedAvatar!;
      }
      final hostAvatar = widget.room.hostAvatarFileId.trim();
      if (hostAvatar.isNotEmpty && !_realProfileImages.contains(hostAvatar)) {
        return hostAvatar == 'koala'
            ? 'assets/images/koala_profile_cover.jpg'
            : hostAvatar;
      }
      return 'assets/images/koala_profile_cover.jpg';
    }

    if (_fetchedAvatar != null && _fetchedAvatar!.isNotEmpty) {
      return _fetchedAvatar!;
    }

    final rawAsset = widget.room.avatarAsset?.trim() ?? '';
    if (rawAsset.isNotEmpty &&
        !rawAsset.contains('avatar_diana') &&
        !rawAsset.contains('avatar_paul')) {
      return rawAsset;
    }

    final hostAvatar = widget.room.hostAvatarFileId.trim();
    if (hostAvatar.isNotEmpty) {
      return hostAvatar;
    }

    final rawFallback = widget.room.assetFallback?.trim() ?? '';
    if (rawFallback.isNotEmpty && !rawFallback.contains('explore_lake')) {
      return rawFallback;
    }

    if (rawAsset.isNotEmpty) return rawAsset;
    if (rawFallback.isNotEmpty) return rawFallback;

    return _realProfileImageFor(
      widget.room.hostName.isNotEmpty ? widget.room.hostName : 'creator',
    );
  }

  Widget _buildAvatarImage() {
    final avatar = _resolveAvatar().trim();
    final fallbackAsset = widget.isHost
        ? 'assets/images/koala_profile_cover.jpg'
        : _realProfileImageFor(
            widget.room.hostName.isNotEmpty ? widget.room.hostName : 'creator',
          );

    if (avatar.startsWith('http://') || avatar.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: avatar,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => Image.asset(
          fallbackAsset,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildAvatarPlaceholder(),
        ),
      );
    } else if (avatar.startsWith('assets/')) {
      return Image.asset(
        avatar,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Image.asset(
          fallbackAsset,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildAvatarPlaceholder(),
        ),
      );
    } else if (avatar.startsWith('/') ||
        avatar.contains(r':\') ||
        File(avatar).existsSync()) {
      final f = File(avatar);
      if (f.existsSync()) {
        return Image.file(
          f,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Image.asset(
            fallbackAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _buildAvatarPlaceholder(),
          ),
        );
      }
    } else if (avatar.isNotEmpty) {
      String url = '';
      if (sl.isRegistered<LiveRepository>()) {
        url = sl<LiveRepository>().avatarUrl(avatar);
      }
      if (url.isNotEmpty &&
          (url.startsWith('http://') || url.startsWith('https://'))) {
        return CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          errorWidget: (_, _, _) => Image.asset(
            fallbackAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _buildAvatarPlaceholder(),
          ),
        );
      }
    }

    return Image.asset(
      fallbackAsset,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _buildAvatarPlaceholder(),
    );
  }

  Widget _buildAvatarPlaceholder() {
    return Container(
      color: const Color(0xFF2C2C2E),
      alignment: Alignment.center,
      child: Text(
        widget.room.hostName.isNotEmpty ? widget.room.hostName[0].toUpperCase() : 'A',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// Preserves live host state across in-app Picture-in-Picture transitions.
class LiveHostSessionCache {
  final LiveRoom room;
  final List<dynamic> comments;
  final DateTime streamStartTime;
  final int viewers;
  final int diamondCount;
  final bool battleActive;
  final int battleSecondsRemaining;
  final int battleLeftScore;
  final int battleRightScore;
  final bool cameraOn;
  final bool muted;
  final bool isFrontCamera;

  LiveHostSessionCache({
    required this.room,
    required this.comments,
    required this.streamStartTime,
    required this.viewers,
    required this.diamondCount,
    required this.battleActive,
    required this.battleSecondsRemaining,
    required this.battleLeftScore,
    required this.battleRightScore,
    required this.cameraOn,
    required this.muted,
    required this.isFrontCamera,
  });
}

