import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:zego_express_engine/zego_express_engine.dart';

import '../../../core/di/injector.dart';
import '../../../core/env/app_env.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../profile/data/profile_repository.dart';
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
  String _description = "I'm going LIVE now!";
  String _selectedMode = 'Go Live';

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
      builder: (context) {
        return Container(
          decoration: BoxDecoration(
            color: Color(0xFF1E1E1E),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.only(top: 12, bottom: 48, left: 16, right: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
                  SizedBox(height: 16),
                  Text('FILTERS', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                  SizedBox(height: 32),
                  Wrap(
                    spacing: 48,
                    runSpacing: 32,
                    alignment: WrapAlignment.center,
                    children: [
                      _buildFilterOption('Makeup', Icons.brush, isNew: true),
                      _buildFilterOption('Beauty', Icons.face_retouching_natural),
                      _buildFilterOption('Masks', Icons.masks_outlined, isNew: true),
                      _buildFilterOption('Lighting', Icons.lightbulb_outline, isNew: true),
                    ],
                  ),
                  SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterOption(String title, IconData icon, {bool isNew = false}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color(0xFF2C2C2E),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white12, width: 1),
              ),
              child: Icon(icon, color: Colors.white, size: 32),
            ),
            if (isNew)
              Positioned(
                top: -6,
                right: -12,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Color(0xFFFA22CC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('NEW', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
        SizedBox(height: 12),
        Text(title, style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
      ],
    );
  }

  void _showDescriptionPopup() {
    final textController = TextEditingController(text: _description);
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black54,
      pageBuilder: (context, anim1, anim2) {
        return Align(
          alignment: Alignment.center,
          child: Material(
            color: Colors.transparent,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color(0xFF1E1E1E), // Dark theme card
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Top row with app name and char count
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.videocam_rounded, color: Color(0xFFFA22CC), size: 16),
                                SizedBox(width: 4),
                                Text(
                                  'AmoraLiv',
                                  style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                            ValueListenableBuilder<TextEditingValue>(
                              valueListenable: textController,
                              builder: (context, value, child) {
                                return Text(
                                  '${value.text.length}/80',
                                  style: TextStyle(color: Colors.white54, fontSize: 12),
                                );
                              },
                            ),
                          ],
                        ),
                        SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: Colors.grey[800],
                              child: Icon(Icons.person, color: Colors.white54),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Me',
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  SizedBox(height: 4),
                                  TextField(
                                    controller: textController,
                                    style: TextStyle(color: Colors.white, fontSize: 14),
                                    maxLength: 80,
                                    maxLines: null,
                                    decoration: InputDecoration(
                                      hintText: 'Enter description...',
                                      hintStyle: TextStyle(color: Colors.white54),
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                      border: InputBorder.none,
                                      counterText: '',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFA22CC).withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: () {
                        setState(() {
                          _description = textController.text;
                        });
                        Navigator.pop(context);
                      },
                      child: const Text(
                        'Set Notification',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'Roboto', color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showSelectEntryGiftModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SelectEntryGiftModal(
        onSelectGift: (gift) {
          _startLive(isPremium: true, entryGift: gift);
        },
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
            title: _description,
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
        title: _description,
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
        title: _description,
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
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.18),
                            width: 1,
                          ),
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
                SafeArea(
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
                            _buildRightIcon(Icons.reply),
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
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Description Box
                        TapBounce(
                          onTap: _showDescriptionPopup,
                          child: Container(
                            height: 72,
                            padding: EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                // Koala Avatar
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(Icons.pets, color: Colors.grey, size: 24),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            'Live Description',
                                            style: TextStyle(
                                              color: Colors.white70,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          Spacer(),
                                          Icon(Icons.edit, color: Colors.white54, size: 14),
                                        ],
                                      ),
                                      SizedBox(height: 4),
                                      Text(
                                        _description.isEmpty ? "I'm going LIVE now!" : _description,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 24),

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
                        SizedBox(height: 24),
                      ],
                    ),
                  ),
                ],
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

  Widget _buildModeItem(String title) {
    final isSelected = _selectedMode == title;
    return TapBounce(
      onTap: () {
        if (title == 'Premium') {
          setState(() => _selectedMode = title);
          _showSelectEntryGiftModal();
        } else if (_selectedMode == title) {
          _startLive();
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
              Icon(Icons.videocam, color: Colors.white, size: 18),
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

class _SelectEntryGiftModal extends StatelessWidget {
  final ValueChanged<LiveGift> onSelectGift;

  const _SelectEntryGiftModal({
    required this.onSelectGift,
  });

  @override
  Widget build(BuildContext context) {
    final entryGifts = [
      LiveGift(
        id: 'g_heart',
        name: 'Heart',
        emoji:
            'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Heart%20suit/3D/heart_suit_3d.png',
        coinCost: 8,
        color: '#FF2D55',
      ),
      LiveGift(
        id: 'g_icecream',
        name: 'Ice Cream',
        emoji:
            'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Ice%20cream/3D/ice_cream_3d.png',
        coinCost: 39,
        color: '#FF9500',
      ),
      LiveGift(
        id: 'g_strawberry',
        name: 'Strawberry',
        emoji:
            'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Strawberry/3D/strawberry_3d.png',
        coinCost: 59,
        color: '#FF3B30',
      ),
      LiveGift(
        id: 'g_party',
        name: 'Party',
        emoji:
            'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Party%20popper/3D/party_popper_3d.png',
        coinCost: 79,
        color: '#AF52DE',
      ),
      LiveGift(
        id: 'g_rose',
        name: 'Rose',
        emoji:
            'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Rose/3D/rose_3d.png',
        coinCost: 99,
        color: '#FF2D55',
      ),
      LiveGift(
        id: 'g_fire',
        name: 'Fire',
        emoji:
            'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Fire/3D/fire_3d.png',
        coinCost: 149,
        color: '#FF9500',
      ),
      LiveGift(
        id: 'g_trophy',
        name: 'Trophy',
        emoji:
            'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Trophy/3D/trophy_3d.png',
        coinCost: 199,
        color: '#FFCC00',
      ),
      LiveGift(
        id: 'g_crown',
        name: 'Crown',
        emoji:
            'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Crown/3D/crown_3d.png',
        coinCost: 499,
        color: '#FFD700',
      ),
      LiveGift(
        id: 'g_diamond',
        name: 'Diamond',
        emoji:
            'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Gem%20stone/3D/gem_stone_3d.png',
        coinCost: 799,
        color: '#5856D6',
      ),
      LiveGift(
        id: 'g_rocket',
        name: 'Rocket',
        emoji:
            'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Rocket/3D/rocket_3d.png',
        coinCost: 999,
        color: '#007AFF',
      ),
      LiveGift(
        id: 'g_ring',
        name: 'Ring',
        emoji:
            'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Ring/3D/ring_3d.png',
        coinCost: 1499,
        color: '#FFD700',
      ),
      LiveGift(
        id: 'g_castle',
        name: 'Castle',
        emoji:
            'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Castle/3D/castle_3d.png',
        coinCost: 2999,
        color: '#9C27B0',
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E1E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFB800).withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.workspace_premium_rounded,
                      color: Color(0xFFFFB800),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'select entry gift',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.4,
                      fontFamily: 'Roboto',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Viewers must send this gift to enter your live room',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 12.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              // Grid of entry gifts
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.52,
                ),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.88,
                  ),
                  itemCount: entryGifts.length,
                  itemBuilder: (context, index) {
                    final gift = entryGifts[index];
                    return TapBounce(
                      onTap: () {
                        Navigator.pop(context);
                        onSelectGift(gift);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2C2C2E),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.08),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CachedNetworkImage(
                              imageUrl: gift.emoji,
                              width: 44,
                              height: 44,
                              fit: BoxFit.contain,
                              placeholder: (ctx, url) => const SizedBox(
                                width: 44,
                                height: 44,
                                child: Center(
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Color(0xFFFA22CC),
                                    ),
                                  ),
                                ),
                              ),
                              errorWidget: (ctx, url, err) => const Icon(
                                CupertinoIcons.gift_fill,
                                color: Color(0xFFFA22CC),
                                size: 36,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              gift.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.monetization_on,
                                  size: 13,
                                  color: Color(0xFFFFC700),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  '${gift.coinCost}',
                                  style: const TextStyle(
                                    color: Color(0xFFFFC700),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
