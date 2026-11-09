import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zego_express_engine/zego_express_engine.dart';

import '../../../core/di/injector.dart';
import '../../../core/env/app_env.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../profile/data/profile_providers.dart';
import '../../profile/data/profile_repository.dart';
import '../../social/data/social_repository.dart';
import 'live_room_screen.dart';
import 'live_providers.dart';
import '../data/live_repository.dart';

class GoLivePreparationScreen extends ConsumerStatefulWidget {
  const GoLivePreparationScreen({super.key});

  @override
  ConsumerState<GoLivePreparationScreen> createState() => _GoLivePreparationScreenState();
}

class _GoLivePreparationScreenState extends ConsumerState<GoLivePreparationScreen> {
  bool _permissionsGranted = false;
  bool _showMaskAlert = true;
  bool _showMatchAlert = true;
  final TextEditingController _descriptionController = TextEditingController();
  final FocusNode _descriptionFocusNode = FocusNode();
  String _selectedMode = 'Go Live';

  String get _effectiveDescription =>
      _descriptionController.text.trim().isNotEmpty
          ? _descriptionController.text.trim()
          : "I'm going LIVE now!";

  bool _isStartingLive = false;
  bool _isConnecting = false;
  int _countdown = 3;
  Timer? _countdownTimer;
  Future<LiveRoom>? _roomCreationFuture;
  bool _isNavigatingToLive = false;

  int? _localViewId;
  Widget? _cameraView;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() {
          _showMaskAlert = false;
          _showMatchAlert = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _descriptionFocusNode.dispose();
    _countdownTimer?.cancel();
    if (_localViewId != null) {
      try {
        ZegoExpressEngine.instance.stopPreview();
        ZegoExpressEngine.instance.destroyCanvasView(_localViewId!);
      } catch (_) {}
      _localViewId = null;
    }
    super.dispose();
  }

  Future<void> _initCamera() async {
    final appId = AppEnv.zegoAppId;
    final appSign = AppEnv.zegoAppSign.trim().toLowerCase();
    final useAppSign = RegExp(r'^[0-9a-f]{64}$').hasMatch(appSign);

    try {
      if (_localViewId != null) {
        try {
          await ZegoExpressEngine.instance.stopPreview();
          await ZegoExpressEngine.instance.destroyCanvasView(_localViewId!);
        } catch (_) {}
        _localViewId = null;
      }
      try {
        await ZegoExpressEngine.destroyEngine();
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 200));

      await ZegoExpressEngine.createEngineWithProfile(
        ZegoEngineProfile(
          appId,
          ZegoScenario.Broadcast,
          appSign: useAppSign ? appSign : null,
          enablePlatformView: true,
        ),
      );
      
      await ZegoExpressEngine.instance.setVideoConfig(
        ZegoVideoConfig.preset(ZegoVideoConfigPreset.Preset360P),
      );
      await ZegoExpressEngine.instance.useFrontCamera(true);
      await ZegoExpressEngine.instance.enableCamera(true);

      final w = await ZegoExpressEngine.instance.createCanvasView((id) {
        _localViewId = id;
        ZegoExpressEngine.instance.startPreview(
          canvas: ZegoCanvas(id, viewMode: ZegoViewMode.AspectFill),
        );
      });
      if (mounted) setState(() => _cameraView = w);
    } catch (e) {
      debugPrint('Live prep camera init failed: $e');
    }
  }

  Future<void> _checkPermissions() async {
    final status = await [Permission.camera, Permission.microphone].request();
    if (status[Permission.camera]?.isGranted == true &&
        status[Permission.microphone]?.isGranted == true) {
      if (mounted) {
        setState(() => _permissionsGranted = true);
        _initCamera();
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Camera and Microphone permissions are required to go live.')),
        );
        Navigator.pop(context);
      }
    }
  }

  void _showMatchPreferencesModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _MatchPreferencesModal(),
    );
  }

  void _showSettingsModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SettingsModal(),
    );
  }

  void _showFiltersModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF141416),
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 28, left: 24, right: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Filters',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Row 1: Makeup, Beauty, Masks (3 columns matching reference)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildCustomFilterOption('Makeup', const _MakeupIconPainter()),
                      _buildCustomFilterOption('Beauty', const _BeautyIconPainter()),
                      _buildCustomFilterOption('Masks', const _MasksIconPainter()),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Row 2: Lighting aligned in Column 1
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildCustomFilterOption('Lighting', const _LightingIconPainter()),
                      const SizedBox(width: 72),
                      const SizedBox(width: 72),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCustomFilterOption(String title, CustomPainter painter) {
    return TapBounce(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$title filter applied'),
            duration: const Duration(seconds: 1),
            backgroundColor: const Color(0xFF1E1C2B),
          ),
        );
      },
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFF262124),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: CustomPaint(
                size: const Size(36, 36),
                painter: painter,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                letterSpacing: -0.1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startLive({bool isPremium = false, LiveGift? entryGift}) {
    if (_isStartingLive || _isNavigatingToLive) return;

    setState(() {
      _isStartingLive = true;
      _isConnecting = false;
      _countdown = 3;
    });

    // Start backend room creation in parallel during countdown
    _roomCreationFuture = _createRoom(isPremium: isPremium, entryGift: entryGift);

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown > 1) {
        setState(() {
          _countdown--;
        });
      } else {
        timer.cancel();
        setState(() {
          _isConnecting = true;
        });
        _proceedToLiveRoom();
      }
    });
  }

  void _skipCountdown() {
    if (!_isStartingLive || _isNavigatingToLive) return;
    _countdownTimer?.cancel();
    setState(() {
      _isConnecting = true;
    });
    _proceedToLiveRoom();
  }

  void _cancelCountdown() {
    _countdownTimer?.cancel();
    setState(() {
      _isStartingLive = false;
      _isConnecting = false;
      _countdown = 3;
      _roomCreationFuture = null;
    });
  }

  Future<LiveRoom> _createRoom({bool isPremium = false, LiveGift? entryGift}) async {
    final liveMode = isPremium ? 'premium' : (_selectedMode == 'Premium' ? 'premium' : 'solo');
    try {
      var room = await ref.read(liveRepositoryProvider).startRoom(
            mode: liveMode,
            title: _effectiveDescription,
          );
      final initialMe = sl.isRegistered<ProfileRepository>()
          ? sl<ProfileRepository>().peekMine()
          : null;
      final myAvatar = (initialMe?.data['avatarFileId'] as String?)?.trim() ?? '';
      final myName = (initialMe?.data['displayName'] as String?)?.trim() ?? '';

      if (room.hostAvatarFileId.isEmpty && myAvatar.isNotEmpty) {
        room = room.copyWith(
          hostAvatarFileId: myAvatar,
          hostName: myName.isNotEmpty ? myName : room.hostName,
        );
      }

      if (isPremium || _selectedMode == 'Premium') {
        room = room.copyWith(
          mode: 'premium',
          entryGift: entryGift,
        );
      }
      return room;
    } catch (e) {
      final initialMe = sl.isRegistered<ProfileRepository>()
          ? sl<ProfileRepository>().peekMine()
          : null;
      final myAvatar = (initialMe?.data['avatarFileId'] as String?)?.trim() ?? '';
      final myName = (initialMe?.data['displayName'] as String?)?.trim() ?? 'Me';

      // Fallback to local room if backend fails
      final now = DateTime.now().millisecondsSinceEpoch;
      return LiveRoom(
        id: 'local_live_$now',
        hostId: initialMe?.$id ?? 'my_id',
        hostName: myName,
        hostAvatarFileId: myAvatar,
        title: _effectiveDescription,
        mode: liveMode,
        status: 'live',
        zegoRoomId: 'room_local_$now',
        viewerCount: 0,
        coHostIds: [],
        startedAt: DateTime.now().toIso8601String(),
        entryGift: entryGift,
      );
    }
  }

  Future<void> _proceedToLiveRoom() async {
    if (_isNavigatingToLive) return;
    _isNavigatingToLive = true;

    LiveRoom? room;
    try {
      if (_roomCreationFuture != null) {
        room = await _roomCreationFuture!;
      }
    } catch (_) {}

    // Fallback if needed
    if (room == null) {
      final initialMe = sl.isRegistered<ProfileRepository>()
          ? sl<ProfileRepository>().peekMine()
          : null;
      final now = DateTime.now().millisecondsSinceEpoch;
      room = LiveRoom(
        id: 'local_live_$now',
        hostId: initialMe?.$id ?? 'my_id',
        hostName: (initialMe?.data['displayName'] as String?)?.trim() ?? 'Me',
        hostAvatarFileId: (initialMe?.data['avatarFileId'] as String?)?.trim() ?? '',
        title: _effectiveDescription,
        mode: _selectedMode == 'Premium' ? 'premium' : 'solo',
        status: 'live',
        zegoRoomId: 'room_local_$now',
        viewerCount: 0,
        coHostIds: [],
        startedAt: DateTime.now().toIso8601String(),
      );
    }

    if (_localViewId != null) {
      try {
        await ZegoExpressEngine.instance.stopPreview();
        await ZegoExpressEngine.instance.destroyCanvasView(_localViewId!);
        _localViewId = null;
      } catch (_) {}
    }

    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => LiveRoomScreen(
          room: room!,
          isHost: true,
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOutCubic,
            ),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  Widget _buildCountdownOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.38),
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: child,
            );
          },
          child: _isConnecting
              ? Column(
                  key: const ValueKey<String>('connecting'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: CircularProgressIndicator(
                        strokeWidth: 3.2,
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                        backgroundColor: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Connecting to live...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Roboto',
                        letterSpacing: 0.2,
                        shadows: [
                          Shadow(
                            color: Colors.black45,
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  key: const ValueKey<String>('countdown'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Starting Live',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Roboto',
                        letterSpacing: -0.2,
                        shadows: [
                          Shadow(
                            color: Colors.black45,
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 36),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      transitionBuilder: (child, animation) {
                        return ScaleTransition(
                          scale: Tween<double>(begin: 1.25, end: 1.0).animate(
                            CurvedAnimation(
                              parent: animation,
                              curve: Curves.easeOutCubic,
                            ),
                          ),
                          child: FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                        );
                      },
                      child: Text(
                        '$_countdown',
                        key: ValueKey<int>(_countdown),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 92,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Roboto',
                          shadows: [
                            Shadow(
                              color: Colors.black45,
                              blurRadius: 16,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),
                    TapBounce(
                      onTap: _skipCountdown,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0x55000000),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Text(
                          'Skip',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Roboto',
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

  @override
  Widget build(BuildContext context) {
    if (!_permissionsGranted) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFFA22CC)),
        ),
      );
    }

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return PopScope(
      canPop: !_isStartingLive,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isStartingLive) {
          _cancelCountdown();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: Colors.black,
          resizeToAvoidBottomInset: false,
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Camera Preview
              if (_cameraView != null)
                Positioned.fill(child: _cameraView!)
              else
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF333333),
                        Color(0xFF111111),
                      ],
                    ),
                  ),
                ),

              if (!_isStartingLive)
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () {
                    if (_descriptionFocusNode.hasFocus) {
                      _descriptionFocusNode.unfocus();
                    }
                  },
                  child: SafeArea(
                    child: Column(
                    children: [
                      // Top Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconButton(
                          icon: Icon(Icons.arrow_back, color: Colors.white, size: 28),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Spacer(),
                        // Right side icons
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            GestureDetector(
                              onTap: _showFiltersModal,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedOpacity(
                                    opacity: _showMaskAlert ? 1.0 : 0.0,
                                    duration: Duration(milliseconds: 500),
                                    child: Container(
                                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        children: [
                                          Text(
                                            'New masks available',
                                            style: TextStyle(
                                              color: Colors.black,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  _buildRightIcon(Icons.auto_awesome),
                                ],
                              ),
                            ),
                            SizedBox(height: 16),
                            TapBounce(
                              onTap: () async {
                                try {
                                  await SharePlus.instance.share(
                                    ShareParams(
                                      text: 'Join my upcoming LIVE stream on Amora! https://amora.live',
                                      subject: 'Join my LIVE on Amora',
                                    ),
                                  );
                                } catch (_) {}
                              },
                              child: Transform.flip(
                                flipX: true,
                                child: _buildRightIcon(Icons.reply_rounded),
                              ),
                            ),
                            SizedBox(height: 16),
                            GestureDetector(
                              onTap: _showSettingsModal,
                              child: _buildRightIcon(Icons.settings_outlined),
                            ),
                            SizedBox(height: 24),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedOpacity(
                                  opacity: _showMatchAlert ? 1.0 : 0.0,
                                  duration: Duration(milliseconds: 500),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.monetization_on, color: Color(0xFFFFC700), size: 16),
                                      SizedBox(width: 4),
                                      Text(
                                        '3,000/min',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                      SizedBox(width: 8),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: _showMatchPreferencesModal,
                                  child: _buildRightIcon(Icons.videocam_outlined),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  Spacer(),

                  // Bottom Area
                  Padding(
                    padding: EdgeInsets.only(
                      left: 16.0,
                      right: 16.0,
                      bottom: bottomInset > 0 ? bottomInset + 12.0 : 24.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Description Section
                        Row(
                          children: [
                            // Left side: User profile image
                            GestureDetector(
                              onTap: () => _descriptionFocusNode.requestFocus(),
                              child: _buildUserProfileAvatar(64),
                            ),
                            const SizedBox(width: 12),
                            // Right side: Live description box
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _descriptionFocusNode.requestFocus(),
                                child: Container(
                                  height: 64,
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  decoration: BoxDecoration(
                                    color: const Color(0x2E000000),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _descriptionController,
                                          focusNode: _descriptionFocusNode,
                                          textAlignVertical: TextAlignVertical.center,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w400,
                                          ),
                                          cursorColor: Colors.white,
                                          decoration: const InputDecoration(
                                            hintText: 'Live description',
                                            hintStyle: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w400,
                                            ),
                                            filled: true,
                                            fillColor: Colors.transparent,
                                            hoverColor: Colors.transparent,
                                            focusColor: Colors.transparent,
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            disabledBorder: InputBorder.none,
                                            errorBorder: InputBorder.none,
                                            focusedErrorBorder: InputBorder.none,
                                            isDense: true,
                                            contentPadding: EdgeInsets.zero,
                                            counterText: '',
                                          ),
                                          maxLines: 1,
                                          maxLength: 80,
                                          textInputAction: TextInputAction.done,
                                          onSubmitted: (_) => _descriptionFocusNode.unfocus(),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      GestureDetector(
                                        onTap: () {
                                          if (_descriptionFocusNode.hasFocus) {
                                            _descriptionFocusNode.unfocus();
                                          } else {
                                            _descriptionFocusNode.requestFocus();
                                          }
                                        },
                                        child: const Icon(
                                          Icons.edit,
                                          color: Colors.white70,
                                          size: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // Mode Selector
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildModeItem('Premium'),
                            _buildModeItem('Go Live'),
                            _buildModeItem('Party'),
                            _buildModeItem('Audio'),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

            // Countdown Overlay
            if (_isStartingLive)
              Positioned.fill(
                child: _buildCountdownOverlay(),
              ),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildRightIcon(IconData icon) {
    return Icon(
      icon,
      color: Colors.white,
      size: 28,
      shadows: [Shadow(color: Colors.black45, blurRadius: 4)],
    );
  }

  Widget _buildUserProfileAvatar(double size) {
    final activeProfile = ref.watch(myProfileProvider) ??
        (sl.isRegistered<ProfileRepository>()
            ? sl<ProfileRepository>().peekMine()
            : null);

    final rawAvatar = (activeProfile?.data['avatarFileId'] as String?)?.trim() ?? '';

    Widget imageWidget;
    if (rawAvatar.isNotEmpty) {
      if (rawAvatar.startsWith('/') ||
          rawAvatar.contains(r':\') ||
          File(rawAvatar).existsSync()) {
        imageWidget = Image.file(
          File(rawAvatar),
          width: size,
          height: size,
          fit: BoxFit.cover,
        );
      } else if (rawAvatar == 'assets/images/koala_profile_cover.jpg' ||
          rawAvatar == 'koala' ||
          rawAvatar.startsWith('assets/')) {
        imageWidget = Image.asset(
          'assets/images/koala_profile_cover.jpg',
          width: size,
          height: size,
          fit: BoxFit.cover,
        );
      } else if (rawAvatar.startsWith('http://') ||
          rawAvatar.startsWith('https://')) {
        imageWidget = CachedNetworkImage(
          imageUrl: rawAvatar,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, _) => Container(color: const Color(0xFF2E2E2E)),
          errorWidget: (_, _, _) => Image.asset(
            'assets/images/koala_profile_cover.jpg',
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        );
      } else {
        final avatarUrl = sl.isRegistered<SocialRepository>()
            ? sl<SocialRepository>().avatarUrl(rawAvatar)
            : '';
        if (avatarUrl.isNotEmpty) {
          imageWidget = CachedNetworkImage(
            imageUrl: avatarUrl,
            width: size,
            height: size,
            fit: BoxFit.cover,
            placeholder: (_, _) => Container(color: const Color(0xFF2E2E2E)),
            errorWidget: (_, _, _) => Image.asset(
              'assets/images/koala_profile_cover.jpg',
              width: size,
              height: size,
              fit: BoxFit.cover,
            ),
          );
        } else {
          imageWidget = Image.asset(
            'assets/images/koala_profile_cover.jpg',
            width: size,
            height: size,
            fit: BoxFit.cover,
          );
        }
      }
    } else {
      imageWidget = Image.asset(
        'assets/images/koala_profile_cover.jpg',
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: size,
        height: size,
        child: imageWidget,
      ),
    );
  }

  IconData _getModeIcon(String title) {
    switch (title) {
      case 'Audio':
        return Icons.mic;
      case 'Premium':
        return Icons.star;
      case 'Party':
        return Icons.celebration;
      case 'Go Live':
      default:
        return Icons.videocam;
    }
  }

  Widget _buildModeItem(String title) {
    final isSelected = _selectedMode == title;
    return TapBounce(
      onTap: () {
        if (_selectedMode == title) {
          _startLive(isPremium: title == 'Premium');
        } else {
          setState(() => _selectedMode = title);
        }
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                )
              : null,
          color: isSelected ? null : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected) ...[
              Icon(_getModeIcon(title), color: Colors.white, size: 18),
              SizedBox(width: 6),
            ],
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsModal extends StatefulWidget {
  @override
  _SettingsModalState createState() => _SettingsModalState();
}

class _SettingsModalState extends State<_SettingsModal> {
  String _speakLive = 'On Request';
  String _inviteParty = 'Everyone';
  String _inviteAudio = 'Everyone';
  String _whoChat = 'Everyone';
  double _battleDuration = 3;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Color(0xFF1E1E1E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            SizedBox(height: 16),
            Center(
              child: Text(
                'SETTINGS',
                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.2),
              ),
            ),
            SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle('Who can speak in my Live'),
                  Row(
                    children: [
                      _buildRadioOption('My Network', _speakLive == 'My Network', () => setState(() => _speakLive = 'My Network')),
                      _buildRadioOption('On Request', _speakLive == 'On Request', () => setState(() => _speakLive = 'On Request')),
                    ],
                  ),
                  SizedBox(height: 24),
                  _buildSectionTitle('Who can invite me in Party'),
                  Row(
                    children: [
                      _buildRadioOption('Everyone', _inviteParty == 'Everyone', () => setState(() => _inviteParty = 'Everyone')),
                      _buildRadioOption('My Network', _inviteParty == 'My Network', () => setState(() => _inviteParty = 'My Network')),
                    ],
                  ),
                  SizedBox(height: 24),
                  _buildSectionTitle('Who can invite me to Audio Room'),
                  Row(
                    children: [
                      _buildRadioOption('Everyone', _inviteAudio == 'Everyone', () => setState(() => _inviteAudio = 'Everyone')),
                      _buildRadioOption('My Network', _inviteAudio == 'My Network', () => setState(() => _inviteAudio = 'My Network')),
                    ],
                  ),
                  SizedBox(height: 24),
                  _buildSectionTitle('Who can chat'),
                  Row(
                    children: [
                      _buildRadioOption('Everyone', _whoChat == 'Everyone', () => setState(() => _whoChat = 'Everyone')),
                      _buildRadioOption('Followers', _whoChat == 'Followers', () => setState(() => _whoChat = 'Followers')),
                    ],
                  ),
                  SizedBox(height: 24),
                  _buildSectionTitle('Battle Duration'),
                  SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [3, 5, 15, 30, 60].map((val) {
                      final isSelected = _battleDuration == val.toDouble();
                      return Text(
                        '$val min',
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.white54,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 13,
                        ),
                      );
                    }).toList(),
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: Color(0xFF333333),
                      inactiveTrackColor: Color(0xFF222222),
                      thumbColor: Colors.white,
                      overlayColor: Colors.white24,
                      trackHeight: 4,
                      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 8),
                      overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
                    ),
                    child: Slider(
                      value: _battleDuration,
                      min: 3,
                      max: 60,
                      divisions: 4, // 5 values
                      onChanged: (val) {
                        // snap to closest allowed value
                        const allowed = [3.0, 5.0, 15.0, 30.0, 60.0];
                        double closest = allowed.first;
                        double minDiff = (val - closest).abs();
                        for (var a in allowed) {
                          double diff = (val - a).abs();
                          if (diff < minDiff) {
                            closest = a;
                            minDiff = diff;
                          }
                        }
                        setState(() => _battleDuration = closest);
                      },
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),
            Divider(color: Colors.white12, height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildBottomButton(Icons.mic_none),
                  _buildBottomButton(CupertinoIcons.gift_fill),
                  _buildBottomButton(Icons.videocam_outlined),
                  _buildBottomButton(Icons.flip),
                  _buildBottomButton(Icons.cameraswitch_outlined),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _buildRadioOption(String title, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: EdgeInsets.only(right: 24),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: isSelected ? Color(0xFFFA22CC) : Colors.white54, width: 2),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xFFFA22CC)),
                      ),
                    )
                  : null,
            ),
            SizedBox(width: 8),
            Text(title, style: TextStyle(color: Colors.white, fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomButton(IconData icon) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: Color(0xFF2C2C2E),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: Colors.white, size: 24),
    );
  }
}

class _MatchPreferencesModal extends StatefulWidget {
  @override
  _MatchPreferencesModalState createState() => _MatchPreferencesModalState();
}

class _MatchPreferencesModalState extends State<_MatchPreferencesModal> {
  int _selectedCoinPrice = 3000;
  bool _matchProfileEnabled = true;
  final Set<String> _selectedTags = {'Single'};

  final List<int> _coinPrices = [50, 100, 200, 300, 400, 500, 700, 1000, 3000];
  final List<String> _tags = [
    'Single',
    'Traveler',
    'Dreamer',
    'Relationships',
    'Dancer',
    'Business',
    'Chill',
    'Social',
    'Artist',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Color(0xFF1E1E1E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 12),
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Text(
                'Match Preferences',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            SizedBox(height: 24),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Match price per minute', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                    SizedBox(height: 8),
                    Text(
                      'Accept invites and earn gifts with the coin price of your choice per minute',
                      style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                    ),
                    SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _coinPrices.map((price) {
                        final isSelected = _selectedCoinPrice == price;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedCoinPrice = price),
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Color(0xFF2C2C2E),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: isSelected ? Colors.white : Colors.white12, width: 1),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.monetization_on, color: Color(0xFFFFC700), size: 14),
                                SizedBox(width: 6),
                                Text(
                                  price >= 1000 ? '${(price / 1000).toStringAsFixed(price % 1000 == 0 ? 0 : 1)},000' : price.toString(),
                                  style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    SizedBox(height: 32),
                    Text('Match profile', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                    SizedBox(height: 8),
                    Text(
                      'Enable Match Profile and receive Match Call invites',
                      style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        _buildMatchProfileButton(true, 'Match On', Icons.videocam_outlined),
                        SizedBox(width: 12),
                        _buildMatchProfileButton(false, 'Match Off', Icons.videocam_off_outlined),
                      ],
                    ),
                    SizedBox(height: 32),
                    Text('About Me', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                    SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _tags.map((tag) {
                        final isSelected = _selectedTags.contains(tag);
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                _selectedTags.remove(tag);
                              } else {
                                _selectedTags.add(tag);
                              }
                            });
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: Color(0xFF2C2C2E),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: isSelected ? Colors.white : Colors.white12, width: 1),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(color: isSelected ? Colors.white : Colors.white70, fontSize: 14, fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    SizedBox(height: 32),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFA22CC),
                        Color(0xFF936CE0),
                        Color(0xFF34ACEA),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFA22CC).withValues(alpha: 0.3),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text('Save Preferences', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMatchProfileButton(bool isEnabledOption, String title, IconData icon) {
    final isSelected = _matchProfileEnabled == isEnabledOption;
    return GestureDetector(
      onTap: () => setState(() => _matchProfileEnabled = isEnabledOption),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Color(0xFF2C2C2E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? Colors.white : Colors.white12, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.white54, size: 16),
            SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white54,
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BeautyIconPainter extends CustomPainter {
  const _BeautyIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    _drawSparkle(canvas, paint, Offset(size.width * 0.38, size.height * 0.50), size.width * 0.28, size.width * 0.075);
    _drawSparkle(canvas, paint, Offset(size.width * 0.72, size.height * 0.28), size.width * 0.15, size.width * 0.045);
    _drawSparkle(canvas, paint, Offset(size.width * 0.72, size.height * 0.74), size.width * 0.13, size.width * 0.04);
  }

  void _drawSparkle(Canvas canvas, Paint paint, Offset center, double rOuter, double rInner) {
    final path = Path();
    for (int i = 0; i < 4; i++) {
      final a = (i * math.pi / 2) - math.pi / 2;
      final tx = center.dx + math.cos(a) * rOuter;
      final ty = center.dy + math.sin(a) * rOuter;
      final ain = a + math.pi / 4;
      final ix = center.dx + math.cos(ain) * rInner;
      final iy = center.dy + math.sin(ain) * rInner;
      if (i == 0) {
        path.moveTo(tx, ty);
      } else {
        path.lineTo(tx, ty);
      }
      path.lineTo(ix, iy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LightingIconPainter extends CustomPainter {
  const _LightingIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final cx = size.width / 2;
    final r = size.width * 0.26;
    final cy = size.height * 0.35;

    final domeRect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    final neckLeft = Offset(cx - size.width * 0.13, size.height * 0.58);
    final neckRight = Offset(cx + size.width * 0.13, size.height * 0.58);

    final startAngle = 145 * math.pi / 180;
    final sweepAngle = 250 * math.pi / 180;
    final domeLeftEnd = Offset(cx + math.cos(startAngle) * r, cy + math.sin(startAngle) * r);

    final bulbPath = Path()
      ..moveTo(neckLeft.dx, neckLeft.dy)
      ..lineTo(domeLeftEnd.dx, domeLeftEnd.dy)
      ..arcTo(domeRect, startAngle, sweepAngle, false)
      ..lineTo(neckRight.dx, neckRight.dy);

    canvas.drawPath(bulbPath, strokePaint);

    final bar1Rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, size.height * 0.63),
        width: size.width * 0.26,
        height: size.height * 0.055,
      ),
      const Radius.circular(2),
    );
    canvas.drawRRect(bar1Rect, fillPaint);

    final bar2Rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, size.height * 0.77),
        width: size.width * 0.18,
        height: size.height * 0.05,
      ),
      const Radius.circular(2),
    );
    canvas.drawRRect(bar2Rect, fillPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MasksIconPainter extends CustomPainter {
  const _MasksIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final cx = size.width / 2;
    final cy = size.height / 2;

    final leftLoop = Path()
      ..moveTo(cx - size.width * 0.24, cy - size.height * 0.14)
      ..cubicTo(
        cx - size.width * 0.46, cy - size.height * 0.18,
        cx - size.width * 0.46, cy + size.height * 0.14,
        cx - size.width * 0.26, cy + size.height * 0.12,
      );
    canvas.drawPath(leftLoop, strokePaint);

    final rightLoop = Path()
      ..moveTo(cx + size.width * 0.24, cy - size.height * 0.14)
      ..cubicTo(
        cx + size.width * 0.46, cy - size.height * 0.18,
        cx + size.width * 0.46, cy + size.height * 0.14,
        cx + size.width * 0.26, cy + size.height * 0.12,
      );
    canvas.drawPath(rightLoop, strokePaint);

    final bodyPath = Path()
      ..moveTo(cx - size.width * 0.25, cy - size.height * 0.14)
      ..quadraticBezierTo(cx, cy - size.height * 0.22, cx + size.width * 0.25, cy - size.height * 0.14)
      ..quadraticBezierTo(cx + size.width * 0.26, cy + size.height * 0.08, cx + size.width * 0.18, cy + size.height * 0.22)
      ..quadraticBezierTo(cx, cy + size.height * 0.32, cx - size.width * 0.18, cy + size.height * 0.22)
      ..quadraticBezierTo(cx - size.width * 0.26, cy + size.height * 0.08, cx - size.width * 0.25, cy - size.height * 0.14)
      ..close();
    canvas.drawPath(bodyPath, fillPaint);

    final slitPaint = Paint()
      ..color = const Color(0xFF262124)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    final slitPath = Path()
      ..moveTo(cx - size.width * 0.12, cy - size.height * 0.04)
      ..quadraticBezierTo(cx, cy + size.height * 0.01, cx + size.width * 0.12, cy - size.height * 0.04);
    canvas.drawPath(slitPath, slitPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MakeupIconPainter extends CustomPainter {
  const _MakeupIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final fillPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cx = size.width / 2;
    final cy = size.height / 2;

    _drawSparkle(canvas, fillPaint, Offset(size.width * 0.76, size.height * 0.24), size.width * 0.11, size.width * 0.035);
    _drawSparkle(canvas, fillPaint, Offset(size.width * 0.81, size.height * 0.44), size.width * 0.065, size.width * 0.02);

    final facePath = Path()
      ..moveTo(cx - size.width * 0.27, cy - size.height * 0.08)
      ..cubicTo(
        cx - size.width * 0.32, cy + size.height * 0.32,
        cx - size.width * 0.05, cy + size.height * 0.36,
        cx, cy + size.height * 0.36,
      )
      ..cubicTo(
        cx + size.width * 0.05, cy + size.height * 0.36,
        cx + size.width * 0.28, cy + size.height * 0.30,
        cx + size.width * 0.26, cy - size.height * 0.02,
      );
    canvas.drawPath(facePath, strokePaint);

    final hairPath = Path()
      ..moveTo(cx - size.width * 0.29, cy - size.height * 0.05)
      ..cubicTo(
        cx - size.width * 0.28, cy - size.height * 0.32,
        cx + size.width * 0.18, cy - size.height * 0.34,
        cx + size.width * 0.20, cy - size.height * 0.16,
      )
      ..cubicTo(
        cx + size.width * 0.06, cy - size.height * 0.10,
        cx - size.width * 0.04, cy - size.height * 0.12,
        cx - size.width * 0.20, cy - size.height * 0.02,
      )
      ..close();
    canvas.drawPath(hairPath, fillPaint);

    canvas.drawCircle(Offset(cx - size.width * 0.13, cy + size.height * 0.08), size.width * 0.045, fillPaint);
    canvas.drawCircle(Offset(cx + size.width * 0.11, cy + size.height * 0.08), size.width * 0.045, fillPaint);
  }

  void _drawSparkle(Canvas canvas, Paint paint, Offset center, double rOuter, double rInner) {
    final path = Path();
    for (int i = 0; i < 4; i++) {
      final a = (i * math.pi / 2) - math.pi / 2;
      final tx = center.dx + math.cos(a) * rOuter;
      final ty = center.dy + math.sin(a) * rOuter;
      final ain = a + math.pi / 4;
      final ix = center.dx + math.cos(ain) * rInner;
      final iy = center.dy + math.sin(ain) * rInner;
      if (i == 0) {
        path.moveTo(tx, ty);
      } else {
        path.lineTo(tx, ty);
      }
      path.lineTo(ix, iy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
