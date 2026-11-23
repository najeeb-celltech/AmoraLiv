import 'dart:async';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:zego_express_engine/zego_express_engine.dart';

import '../../../core/di/injector.dart';
import '../../../core/env/app_env.dart';
import '../../../core/theme/app_theme.dart';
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

  // Settings state matching live room settings
  String _settingWhoCanSpeak = 'My network';
  String _settingWhoCanInviteParty = 'Everyone';
  String _settingWhoCanInviteAudio = 'Everyone';
  String _settingWhoCanChat = 'Everyone';
  double _settingBattleDuration = 30.0;
  bool _muted = false;
  bool _cameraOn = true;
  bool _isMirrored = false;
  bool _isFrontCamera = true;

  Future<void> _toggleMute() async {
    final nextMuted = !_muted;
    setState(() => _muted = nextMuted);
    ref.read(liveHostSettingsProvider.notifier).updateMuted(nextMuted);
    try {
      await ZegoExpressEngine.instance.muteMicrophone(nextMuted);
    } catch (e) {
      debugPrint('Error toggling microphone mute: $e');
    }
  }

  Future<void> _toggleCamera() async {
    final nextCamera = !_cameraOn;
    setState(() => _cameraOn = nextCamera);
    ref.read(liveHostSettingsProvider.notifier).updateCameraOn(nextCamera);
    try {
      await ZegoExpressEngine.instance.enableCamera(nextCamera);
    } catch (e) {
      debugPrint('Error toggling camera: $e');
    }
  }

  Future<void> _toggleMirror() async {
    final next = !_isMirrored;
    setState(() => _isMirrored = next);
    ref.read(liveHostSettingsProvider.notifier).updateIsMirrored(next);
    try {
      await ZegoExpressEngine.instance.setVideoMirrorMode(
        next ? ZegoVideoMirrorMode.BothMirror : ZegoVideoMirrorMode.NoMirror,
      );
    } catch (e) {
      debugPrint('Error toggling mirror mode: $e');
    }
  }

  Future<void> _flipCamera() async {
    _isFrontCamera = !_isFrontCamera;
    ref.read(liveHostSettingsProvider.notifier).updateIsFrontCamera(_isFrontCamera);
    try {
      await ZegoExpressEngine.instance.useFrontCamera(_isFrontCamera);
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Flip camera error: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    final initialSettings = ref.read(liveHostSettingsProvider);
    _settingWhoCanSpeak = initialSettings.whoCanSpeak;
    _settingWhoCanInviteParty = initialSettings.whoCanInviteParty;
    _settingWhoCanInviteAudio = initialSettings.whoCanInviteAudio;
    _settingWhoCanChat = initialSettings.whoCanChat;
    _settingBattleDuration = initialSettings.battleDuration;
    _muted = initialSettings.muted;
    _cameraOn = initialSettings.cameraOn;
    _isMirrored = initialSettings.isMirrored;
    _isFrontCamera = initialSettings.isFrontCamera;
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
    final s = ref.read(liveHostSettingsProvider);
    _settingWhoCanSpeak = s.whoCanSpeak;
    _settingWhoCanInviteParty = s.whoCanInviteParty;
    _settingWhoCanInviteAudio = s.whoCanInviteAudio;
    _settingWhoCanChat = s.whoCanChat;
    _settingBattleDuration = s.battleDuration;
    _muted = s.muted;
    _cameraOn = s.cameraOn;
    _isMirrored = s.isMirrored;
    _isFrontCamera = s.isFrontCamera;

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Container(
              decoration: const BoxDecoration(
                color: Color(0xFF101012),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Centered top drag handle
                      Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Centered Title "Settings"
                      const Center(
                        child: Text(
                          'Settings',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Roboto',
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      // 1. Who can speak in my live
                      _buildSettingSection(
                        title: 'Who can speak in my live',
                        option1: 'My network',
                        option2: 'On request',
                        currentSelection: _settingWhoCanSpeak,
                        onSelect: (val) {
                          setModalState(() => _settingWhoCanSpeak = val);
                          setState(() => _settingWhoCanSpeak = val);
                          ref.read(liveHostSettingsProvider.notifier).updateWhoCanSpeak(val);
                        },
                      ),
                      const SizedBox(height: 22),
                      // 2. Who can invite me in party
                      _buildSettingSection(
                        title: 'Who can invite me in party',
                        option1: 'Everyone',
                        option2: 'My network',
                        currentSelection: _settingWhoCanInviteParty,
                        onSelect: (val) {
                          setModalState(() => _settingWhoCanInviteParty = val);
                          setState(() => _settingWhoCanInviteParty = val);
                          ref.read(liveHostSettingsProvider.notifier).updateWhoCanInviteParty(val);
                        },
                      ),
                      const SizedBox(height: 22),
                      // 3. Who can invite me to audio room
                      _buildSettingSection(
                        title: 'Who can invite me to audio room',
                        option1: 'Everyone',
                        option2: 'My network',
                        currentSelection: _settingWhoCanInviteAudio,
                        onSelect: (val) {
                          setModalState(() => _settingWhoCanInviteAudio = val);
                          setState(() => _settingWhoCanInviteAudio = val);
                          ref.read(liveHostSettingsProvider.notifier).updateWhoCanInviteAudio(val);
                        },
                      ),
                      const SizedBox(height: 22),
                      // 4. Who can chat
                      _buildSettingSection(
                        title: 'Who can chat',
                        option1: 'Everyone',
                        option2: 'Followers',
                        currentSelection: _settingWhoCanChat,
                        onSelect: (val) {
                          setModalState(() => _settingWhoCanChat = val);
                          setState(() => _settingWhoCanChat = val);
                          ref.read(liveHostSettingsProvider.notifier).updateWhoCanChat(val);
                        },
                      ),
                      const SizedBox(height: 22),
                      // 5. Battle duration
                      _buildBattleDurationSection(
                        value: _settingBattleDuration,
                        onChanged: (val) {
                          setModalState(() => _settingBattleDuration = val);
                          setState(() {
                            _settingBattleDuration = val;
                          });
                          ref.read(liveHostSettingsProvider.notifier).updateBattleDuration(val);
                        },
                      ),
                      const SizedBox(height: 24),
                      // Separation line just above bottom icons
                      Divider(
                        color: Colors.white.withValues(alpha: 0.20),
                        height: 1,
                        thickness: 1.0,
                      ),
                      const SizedBox(height: 20),
                      // Bottom row of 5 circular quick actions: Mic, Gift, Video, Mirror, Flip
                      Row(
                        children: [
                          Expanded(
                            child: _buildSettingsBottomActionButton(
                              iconWidget: Icon(
                                _muted
                                    ? Icons.mic_off_rounded
                                    : Icons.mic_rounded,
                                color: _muted
                                    ? const Color(0xFFFF5252)
                                    : Colors.white,
                                size: 26,
                              ),
                              label: 'Mic',
                              onTap: () async {
                                await _toggleMute();
                                setModalState(() {});
                              },
                            ),
                          ),
                          Expanded(
                            child: _buildSettingsBottomActionButton(
                              iconWidget: const Icon(
                                LucideIcons.gift,
                                color: Colors.white,
                                size: 26,
                              ),
                              label: 'Gift',
                              onTap: () {
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Gifts are available once live starts'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                            ),
                          ),
                          Expanded(
                            child: _buildSettingsBottomActionButton(
                              iconWidget: Icon(
                                _cameraOn
                                    ? Icons.videocam_rounded
                                    : Icons.videocam_off_rounded,
                                color: _cameraOn
                                    ? Colors.white
                                    : const Color(0xFFFF5252),
                                size: 26,
                              ),
                              label: 'Video',
                              onTap: () async {
                                await _toggleCamera();
                                setModalState(() {});
                              },
                            ),
                          ),
                          Expanded(
                            child: _buildSettingsBottomActionButton(
                              iconWidget: const Icon(
                                Icons.flip_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                              label: 'Mirror',
                              onTap: () async {
                                await _toggleMirror();
                                setModalState(() {});
                              },
                            ),
                          ),
                          Expanded(
                            child: _buildSettingsBottomActionButton(
                              iconWidget: const Icon(
                                Icons.flip_camera_ios_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                              label: 'Flip',
                              onTap: () async {
                                await _flipCamera();
                                setModalState(() {});
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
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
                      _buildFilterOption('Makeup', Icons.face_retouching_natural),
                      _buildFilterOption('Beauty', Icons.auto_awesome),
                      _buildFilterOption('Masks', Icons.masks),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Row 2: Lighting aligned in Column 1
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildFilterOption('Lighting', Icons.lightbulb_outline),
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

  Widget _buildFilterOption(String title, IconData icon) {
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
              child: Icon(
                icon,
                color: Colors.white,
                size: 32,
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
      final rawMyAvatar = (initialMe?.data['avatarFileId'] as String?)?.trim() ?? '';
      final myAvatar = (rawMyAvatar.isEmpty || rawMyAvatar == 'koala')
          ? 'assets/images/koala_profile_cover.jpg'
          : rawMyAvatar;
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
      final rawMyAvatar = (initialMe?.data['avatarFileId'] as String?)?.trim() ?? '';
      final myAvatar = (rawMyAvatar.isEmpty || rawMyAvatar == 'koala')
          ? 'assets/images/koala_profile_cover.jpg'
          : rawMyAvatar;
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
      final rawMyAvatar = (initialMe?.data['avatarFileId'] as String?)?.trim() ?? '';
      final myAvatar = (rawMyAvatar.isEmpty || rawMyAvatar == 'koala')
          ? 'assets/images/koala_profile_cover.jpg'
          : rawMyAvatar;
      final now = DateTime.now().millisecondsSinceEpoch;
      room = LiveRoom(
        id: 'local_live_$now',
        hostId: initialMe?.$id ?? 'my_id',
        hostName: (initialMe?.data['displayName'] as String?)?.trim() ?? 'Me',
        hostAvatarFileId: myAvatar,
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

    ref.read(liveHostSettingsProvider.notifier).updateAll(
      whoCanSpeak: _settingWhoCanSpeak,
      whoCanInviteParty: _settingWhoCanInviteParty,
      whoCanInviteAudio: _settingWhoCanInviteAudio,
      whoCanChat: _settingWhoCanChat,
      battleDuration: _settingBattleDuration,
      muted: _muted,
      cameraOn: _cameraOn,
      isMirrored: _isMirrored,
      isFrontCamera: _isFrontCamera,
    );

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
              if (_cameraView != null && _cameraOn)
                Positioned.fill(child: RepaintBoundary(child: _cameraView!))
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
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        // Right side icons
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              GestureDetector(
                                onTap: _showFiltersModal,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: AnimatedOpacity(
                                        opacity: _showMaskAlert ? 1.0 : 0.0,
                                        duration: Duration(milliseconds: 500),
                                        child: Container(
                                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            'New masks available',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: Colors.black,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                            ),
                                          ),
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
                                  Flexible(
                                    child: AnimatedOpacity(
                                      opacity: _showMatchAlert ? 1.0 : 0.0,
                                      duration: Duration(milliseconds: 500),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.monetization_on, color: Color(0xFFFFC700), size: 16),
                                          SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              '3,000/min',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                          SizedBox(width: 8),
                                        ],
                                      ),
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
                        LayoutBuilder(
                          builder: (context, constraints) {
                            return FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.center,
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minWidth: constraints.maxWidth,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    _buildModeItem('Premium'),
                                    _buildModeItem('Go Live'),
                                    _buildModeItem('Party'),
                                    _buildModeItem('Audio'),
                                  ],
                                ),
                              ),
                            );
                          },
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
              maxLines: 1,
              softWrap: false,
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
  Widget _buildSettingsBottomActionButton({
    required Widget iconWidget,
    required String label,
    required VoidCallback onTap,
  }) {
    return TapBounce(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: Color(0x2E000000),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: iconWidget,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontFamily: 'Roboto',
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingSection({
    required String title,
    required String option1,
    required String option2,
    required String currentSelection,
    required ValueChanged<String> onSelect,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w500,
            fontFamily: 'Roboto',
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSettingRadioOption(
                label: option1,
                selected: currentSelection == option1,
                onTap: () => onSelect(option1),
              ),
            ),
            Expanded(
              child: _buildSettingRadioOption(
                label: option2,
                selected: currentSelection == option2,
                onTap: () => onSelect(option2),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSettingRadioOption({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected
                    ? AppColors.brandPrimary
                    : Colors.white.withValues(alpha: 0.85),
                width: 2.0,
              ),
            ),
            alignment: Alignment.center,
            child: selected
                ? Container(
                    width: 11,
                    height: 11,
                    decoration: const BoxDecoration(
                      color: AppColors.brandPrimary,
                      shape: BoxShape.circle,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white.withValues(alpha: 0.85),
                fontSize: 14.5,
                fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
                fontFamily: 'Roboto',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBattleDurationSection({
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    const stops = [3, 15, 30, 45, 60];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Battle duration',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w500,
                fontFamily: 'Roboto',
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0x2E000000),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${value.round()} min',
                style: const TextStyle(
                  color: AppColors.brandPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Roboto',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 6,
            activeTrackColor: Colors.white,
            inactiveTrackColor: Colors.white.withValues(alpha: 0.16),
            thumbColor: Colors.white,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 11),
            overlayColor: Colors.white.withValues(alpha: 0.1),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
            trackShape: const RoundedRectSliderTrackShape(),
            valueIndicatorColor: AppColors.brandPrimary,
            valueIndicatorTextStyle: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              fontFamily: 'Roboto',
            ),
            showValueIndicator: ShowValueIndicator.onlyForDiscrete,
          ),
          child: Slider(
            value: value.clamp(3.0, 60.0),
            min: 3.0,
            max: 60.0,
            divisions: 57,
            label: '${value.round()} min',
            onChanged: (val) => onChanged(val.roundToDouble()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final n in stops)
                GestureDetector(
                  onTap: () => onChanged(n.toDouble()),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                    child: Text(
                      '$n',
                      style: TextStyle(
                        color: (value.round() == n)
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.6),
                        fontSize: 13,
                        fontWeight: (value.round() == n)
                            ? FontWeight.w700
                            : FontWeight.w400,
                        fontFamily: 'Roboto',
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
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

