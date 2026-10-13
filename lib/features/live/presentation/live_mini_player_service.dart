import 'dart:async';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/widgets/tap_bounce.dart';
import '../../../main.dart' show navigatorKey;
import '../data/live_repository.dart';
import 'live_swipe_screen.dart';
import 'pip_permission_service.dart';

/// Global manager for Tango-style floating Picture-in-Picture live mini player.
class LiveMiniPlayerService {
  LiveMiniPlayerService._();
  static final LiveMiniPlayerService instance = LiveMiniPlayerService._();

  OverlayEntry? _overlayEntry;
  LiveRoom? _currentRoom;
  List<LiveRoom> _rooms = [];
  int _currentIndex = 0;

  bool get isShowing => _overlayEntry != null;

  void showMiniPlayer({
    required BuildContext context,
    required LiveRoom room,
    List<LiveRoom>? rooms,
    int currentIndex = 0,
  }) {
    _currentRoom = room;
    _rooms = (rooms != null && rooms.isNotEmpty) ? rooms : [room];
    _currentIndex = currentIndex.clamp(0, _rooms.length - 1);

    // Pop the current full-screen live view
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }

    _showOverlay();
  }

  void _showOverlay() {
    close();

    final overlayState = navigatorKey.currentState?.overlay;
    if (overlayState == null || _currentRoom == null) return;

    _overlayEntry = OverlayEntry(
      builder: (context) => LiveFloatingMiniPlayer(
        room: _currentRoom!,
        onMaximize: maximize,
        onClose: close,
      ),
    );

    overlayState.insert(_overlayEntry!);
  }

  void maximize() {
    final room = _currentRoom;
    final rooms = List<LiveRoom>.from(_rooms);
    final index = _currentIndex;

    close();

    if (room != null) {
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

  void close() {
    try {
      if (_overlayEntry != null) {
        _overlayEntry?.remove();
      }
    } catch (_) {}
    _overlayEntry = null;
  }
}

/// Tango-style floating miniplayer widget with Dragging, Close icon, Maximize icon, and live playback.
class LiveFloatingMiniPlayer extends StatefulWidget {
  final LiveRoom room;
  final VoidCallback onMaximize;
  final VoidCallback onClose;

  const LiveFloatingMiniPlayer({
    super.key,
    required this.room,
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

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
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

  Future<void> _onSettingsTap() async {
    _hideControlsTimer?.cancel();
    setState(() {
      _showControls = false;
    });
    await PipPermissionService.openPipSettings();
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

  @override
  void dispose() {
    _hideControlsTimer?.cancel();
    _controller?.dispose();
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

                  // 2. Live video stream (smoothly playing on top when ready)
                  if (_controller != null && _isVideoInitialized && _controller!.value.isInitialized)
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

                  // 3. Subtle gradient overlay at bottom for creator pill contrast
                  Positioned(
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
                  ),

                  // 4. Bottom Info Pill: Creator Avatar + Name + LIVE badge
                  Positioned(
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
                            child: (widget.room.avatarAsset != null && widget.room.avatarAsset!.isNotEmpty)
                                ? Image.asset(
                                    widget.room.avatarAsset!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => _buildAvatarPlaceholder(),
                                  )
                                : ((widget.room.assetFallback != null && widget.room.assetFallback!.isNotEmpty)
                                    ? Image.asset(
                                        widget.room.assetFallback!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => _buildAvatarPlaceholder(),
                                      )
                                    : _buildAvatarPlaceholder()),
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
                  ),

                  // 5. Controls Overlay (Close + Small Settings + Maximize + Scrim)
                  // HELD INVISIBLE WHILE IDLE, SHOWN WHEN USER TAPS
                  Positioned.fill(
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

                            // Top Bar: Small Settings Icon (left) and Close Icon (right) placed freely without circles
                            Positioned(
                              top: 6,
                              left: 6,
                              right: 6,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  // Small Settings Icon (Picture-in-Picture system settings)
                                  TapBounce(
                                    onTap: _onSettingsTap,
                                    child: const Padding(
                                      padding: EdgeInsets.all(6.0),
                                      child: Icon(
                                        Icons.settings_outlined,
                                        color: Colors.white,
                                        size: 20,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black,
                                            blurRadius: 8,
                                          ),
                                          Shadow(
                                            color: Colors.black87,
                                            blurRadius: 3,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  // Close (X) Icon placed freely without circle background
                                  TapBounce(
                                    onTap: widget.onClose,
                                    child: const Padding(
                                      padding: EdgeInsets.all(6.0),
                                      child: Icon(
                                        Icons.close_rounded,
                                        color: Colors.white,
                                        size: 22,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black,
                                            blurRadius: 8,
                                          ),
                                          Shadow(
                                            color: Colors.black87,
                                            blurRadius: 3,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Center: Maximize / Fullscreen Icon placed freely without circle background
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
                                      Shadow(
                                        color: Colors.black,
                                        blurRadius: 10,
                                      ),
                                      Shadow(
                                        color: Colors.black87,
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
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
