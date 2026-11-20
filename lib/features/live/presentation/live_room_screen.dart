import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:appwrite/appwrite.dart' hide Permission;
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:zego_express_engine/zego_express_engine.dart';

import '../../../core/di/injector.dart';
import '../../../core/env/app_env.dart';
import '../../../core/moderation/ai_filtering_label.dart';
import '../../../core/moderation/moderation_copy.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../calls/data/calls_repository.dart';
import '../../profile/data/profile_repository.dart';
import '../../profile/presentation/manage_admins_screen.dart';
import '../../social/presentation/profile_view_screen.dart';
import '../../wallet/presentation/wallet_providers.dart';
import '../data/live_repository.dart';
import 'coin_race_board.dart';
import 'live_battle_bar.dart';
import 'gift_picker_sheet.dart';
import 'host_invite_panel.dart';
import 'live_mini_player_service.dart';
import 'pip_permission_service.dart';
import 'live_providers.dart';
import 'package:share_plus/share_plus.dart';
import '../../chat/data/chat_repository.dart';
import '../../chat/presentation/chat_thread_screen.dart';
import '../../social/presentation/social_providers.dart';
import 'become_a_fan_sheet.dart';
import 'live_creator_profile_sheet.dart';
import 'gifters_viewers_sheet.dart';
import '../../history/presentation/history_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../main.dart' show navigatorKey;
import '../../home/presentation/home_shell.dart';

class LiveRoomScreen extends ConsumerStatefulWidget {
  final LiveRoom room;
  final bool isHost;
  final bool hostInvited;
  final bool isResumingFromPip;
  final VoidCallback? onBack;
  final LiveRoom? parentRoom;
  final bool fastExitOnBack;

  const LiveRoomScreen({
    super.key,
    required this.room,
    required this.isHost,
    this.hostInvited = false,
    this.isResumingFromPip = false,
    this.onBack,
    this.parentRoom,
    this.fastExitOnBack = false,
  });

  static OverlayEntry? _overlayEntry;

  static void show(
    BuildContext context, {
    required LiveRoom room,
    required bool isHost,
    bool hostInvited = false,
  }) {
    LiveMiniPlayerService.instance.close();
    closeOverlay();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LiveRoomScreen(
          room: room,
          isHost: isHost,
          hostInvited: hostInvited,
        ),
      ),
    );
  }

  static void closeOverlay() {
    if (_overlayEntry != null) {
      try {
        _overlayEntry!.remove();
      } catch (_) {}
      _overlayEntry = null;
    }
  }

  @override
  ConsumerState<LiveRoomScreen> createState() => _LiveRoomScreenState();
}

class _Comment {
  final String id;
  final String from;
  final String text;
  final bool pending;
  final String? avatar;
  final String? userId;

  _Comment(
    this.from,
    this.text, {
    this.id = '',
    this.pending = false,
    this.avatar,
    this.userId,
  });

  bool get isSafety => isChatSafetyNotice(text);

  _Comment copyWith({
    String? id,
    String? text,
    bool? pending,
    String? avatar,
    String? userId,
  }) => _Comment(
    from,
    text ?? this.text,
    id: id ?? this.id,
    pending: pending ?? this.pending,
    avatar: avatar ?? this.avatar,
    userId: userId ?? this.userId,
  );
}

class _GiftBurst {
  final String emoji;
  final String name;
  final String from;
  _GiftBurst(this.emoji, this.name, this.from);
}

class _StageAsk {
  final String uid;
  final String name;
  _StageAsk(this.uid, this.name);
}

class _StreamGifterItem {
  final String userId;
  final String name;
  final String? avatar;
  int diamonds;
  final String? lastGiftName;
  final String? lastGiftEmoji;

  _StreamGifterItem({
    required this.userId,
    required this.name,
    this.avatar,
    required this.diamonds,
    this.lastGiftName,
    this.lastGiftEmoji,
  });
}

class _LiveRoomScreenState extends ConsumerState<LiveRoomScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver, RouteAware {
  PageRoute<dynamic>? _pipSubscribedRoute;
  late LiveRoom _room;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute && route != _pipSubscribedRoute) {
      if (_pipSubscribedRoute != null) {
        livePipRouteObserver.unsubscribe(this);
      }
      _pipSubscribedRoute = route;
      livePipRouteObserver.subscribe(this, route);
      LiveMiniPlayerService.instance.setLiveRouteState(
        this,
        mounted: true,
        isForeground: route.isCurrent,
      );
    }
  }

  @override
  void didPush() => LiveMiniPlayerService.instance
      .setLiveRouteState(this, mounted: true, isForeground: true);

  @override
  void didPopNext() => LiveMiniPlayerService.instance
      .setLiveRouteState(this, mounted: true, isForeground: true);

  // A full page (creator profile, post/video viewer, chat...) covers the live:
  // native PiP must not arm while the user is exploring non-live content.
  @override
  void didPushNext() => LiveMiniPlayerService.instance
      .setLiveRouteState(this, mounted: true, isForeground: false);

  late int _diamondCount;
  bool _streamEnded = false;
  DateTime? _streamStartTime;
  Duration _streamDuration = Duration.zero;
  int _finalViewers = 0;
  int _finalDiamonds = 0;
  final List<_StreamGifterItem> _sessionGifters = [];
  bool _showMilestoneBanner = true;
  Timer? _streamDurationTimer;
  bool _ready = false;
  bool _isTransitioningToPip = false;
  bool _leaving = false;
  bool _joinFailed = false;
  bool _muted = false;
  bool _showCreatorThumbnailFanOverlay = false;
  bool _creatorProfileOpen = false;
  String? _creatorAvatar;
  bool _cameraOn = true;
  bool _isFrontCamera = true;
  bool _speakerMuted = false;
  bool _isMirrored = false;
  bool _onStage = false;
  bool _joiningStage = false;
  bool _giftPickerOpen = false;
  bool _invitePanelOpen = false;
  bool _racePanelOpen = false;
  bool _joiningRace = false;
  bool _invitedByHost = false;
  bool _following = false;
  bool _isCommenting = false;
  CoinRace? _race;
  bool _battleActive = false;
  int _battleLeftScore = 0;
  int _battleRightScore = 0;
  int _battleSecondsRemaining = 0;
  int _configuredBattleDurationSec = 30 * 60; // 30 min default
  final int _configuredTargetCoins = 500;
  int _creatorDemoBattleSeconds =
      180; // Demo battle countdown for creator's live screen
  String _settingWhoCanSpeak = 'My network';
  String _settingWhoCanInviteParty = 'Everyone';
  String _settingWhoCanInviteAudio = 'Everyone';
  String _settingWhoCanChat = 'Everyone';
  double _settingBattleDuration = 30.0;

  bool get _isBattleActive =>
      (_race != null && _race!.isActive) ||
      (_battleActive && _battleSecondsRemaining > 0);
  String? _giftRacerId;
  String _authId = '';
  String? _myAvatar;
  final List<_StageAsk> _pendingAsks = [];
  String? _featuredSlot;
  String _displayName = 'AmoraLiv user';
  String _zegoUserId = '';
  int _viewers = 1;
  int _localViewId = -1;
  final Map<String, int> _remoteViews = {};
  final List<String> _remoteStreams = [];
  final Map<String, GlobalKey> _canvasKeys = {};
  final List<_Comment> _comments = [];
  final _commentCtrl = TextEditingController();
  final _commentFocus = FocusNode();
  Timer? _heartbeat;
  Timer? _joinTimeout;
  Timer? _raceTick;
  RealtimeSubscription? _commentSub;
  RealtimeSubscription? _roomSub;
  late final LiveRepository _liveRepo;
  _GiftBurst? _burst;
  late final AnimationController _burstAnim;
  Timer? _simChatTimer;
  final List<_FloatingHeart> _hearts = [];
  final List<_TapHeart> _tapHearts = [];
  bool _cleanMode = false;
  double _dragStartY = 0;
  List<LiveGift> _gifts = [
    LiveGift(
      id: 'g_star',
      name: 'Star',
      emoji:
          'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Star/3D/star_3d.png',
      coinCost: 0,
      color: '#FFD700',
    ),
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
  ];
  VideoPlayerController? _demoVideo;

  void _toggleCleanMode() {
    if (_isCommenting || _commentFocus.hasFocus) {
      _closeCommentInput();
      return;
    }
    if (widget.isHost) return;
    setState(() {
      _cleanMode = !_cleanMode;
    });
  }

  void _handleDoubleTapLike(Offset position) {
    if (!mounted || _leaving) return;
    if (_isCommenting || _commentFocus.hasFocus) {
      _closeCommentInput();
    }
    final random = Random();
    final colors = [
      const Color(0xFFFF2D55),
      const Color(0xFFFF375F),
      const Color(0xFFFF3B30),
      const Color(0xFFFF2D70),
      const Color(0xFFFF6482),
      const Color(0xFFAF52DE),
    ];
    final color = colors[random.nextInt(colors.length)];
    final angle = (random.nextDouble() * 0.5) - 0.25;

    setState(() {
      _tapHearts.add(
        _TapHeart(
          key: UniqueKey(),
          position: position,
          angle: angle,
          color: color,
        ),
      );
      if (_tapHearts.length > 20) {
        _tapHearts.removeAt(0);
      }
    });

    _spawnFloatingHeart(color);

    try {
      ZegoExpressEngine.instance.sendBarrageMessage(
        _room.zegoRoomId,
        jsonEncode({'t': 'like'}),
      );
    } catch (_) {}
  }

  void _spawnFloatingHeart([Color? color]) {
    if (!mounted || _leaving) return;
    final random = Random();
    final colors = [
      const Color(0xFFFF2D55),
      const Color(0xFFFF375F),
      const Color(0xFFFF3B30),
      const Color(0xFFFF2D70),
      const Color(0xFFFF6482),
      const Color(0xFFAF52DE),
    ];
    final c = color ?? colors[random.nextInt(colors.length)];
    final x = (random.nextDouble() * 60) - 30;
    setState(() {
      _hearts.add(_FloatingHeart(UniqueKey(), x, c));
      if (_hearts.length > 25) {
        _hearts.removeAt(0);
      }
    });
  }

  static const _localSlot = '__local__';
  static const _maxOnStage = 4;

  bool get _canPublish => widget.isHost || _onStage;
  bool get _stageFull => _stageSlots.length >= _maxOnStage;

  /// ZEGO stream IDs must stay short and [A-Za-z0-9_].
  String get _selfStreamId {
    final id = _zegoUserId.isEmpty ? 'host' : _zegoUserId;
    return id.length <= 64 ? id : id.substring(0, 64);
  }

  String get _hostStreamId => sanitizeZegoUserId(_room.hostId);

  GlobalKey _canvasKey(String slot) =>
      _canvasKeys.putIfAbsent(slot, () => GlobalKey());

  List<String> get _stageSlots {
    final slots = <String>[];
    if (_canPublish) slots.add(_localSlot);
    for (final id in _remoteStreams) {
      if (!slots.contains(id)) slots.add(id);
    }
    return slots;
  }

  String? get _defaultMainSlot {
    final slots = _stageSlots;
    if (slots.isEmpty) return null;
    if (widget.isHost && slots.contains(_localSlot)) return _localSlot;
    if (slots.contains(_hostStreamId)) return _hostStreamId;
    return slots.first;
  }

  String? get _mainSlot {
    final slots = _stageSlots;
    if (slots.isEmpty) return null;
    if (_featuredSlot != null && slots.contains(_featuredSlot)) {
      return _featuredSlot;
    }
    return _defaultMainSlot;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Rebuild when keyboard focus changes so the bottom bar switches
    // between the comment pill and the text field.
    _commentFocus.addListener(() {
      if (mounted) setState(() {});
    });
    // Held directly so teardown paths can still reach the backend.
    _liveRepo = ref.read(liveRepositoryProvider);
    _room = widget.room;
    LiveMiniPlayerService.instance.registerActiveLiveStream(
      room: _room,
      rooms: [_room],
      currentIndex: 0,
    );
    _diamondCount =
        ref.read(roomDiamondsMapProvider)[_room.id] ??
        (_room.diamondCount ?? _room.effectiveDiamonds);
    final parsedStart = DateTime.tryParse(_room.startedAt)?.toLocal();
    if (parsedStart != null &&
        !parsedStart.isAfter(DateTime.now()) &&
        DateTime.now().difference(parsedStart).inDays < 1) {
      _streamStartTime = parsedStart;
    } else {
      _streamStartTime = DateTime.now();
    }
    _streamDurationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_streamEnded) {
        final now = DateTime.now();
        final start = _streamStartTime ?? now;
        final d = now.difference(start);
        _streamDuration = d.isNegative ? Duration.zero : d;
      }
    });
    _onStage = widget.isHost;
    _invitedByHost = widget.hostInvited && !widget.isHost;
    _viewers = _room.viewerCount.clamp(1, 1 << 20);
    if (widget.isResumingFromPip) {
      _ready = true;
      final saved = LiveMiniPlayerService.instance.savedHostSession;
      if (saved != null && saved.room.id == _room.id) {
        _comments.addAll(saved.comments.cast<_Comment>());
        _streamStartTime = saved.streamStartTime;
        _viewers = saved.viewers;
        _diamondCount = saved.diamondCount;
        _battleActive = saved.battleActive;
        _battleSecondsRemaining = saved.battleSecondsRemaining;
        _battleLeftScore = saved.battleLeftScore;
        _battleRightScore = saved.battleRightScore;
        _cameraOn = saved.cameraOn;
        _muted = saved.muted;
        _isFrontCamera = saved.isFrontCamera;
        LiveMiniPlayerService.instance.savedHostSession = null;
      }
    } else {
      final initialHostSettings = ref.read(liveHostSettingsProvider);
      _settingWhoCanSpeak = initialHostSettings.whoCanSpeak;
      _settingWhoCanInviteParty = initialHostSettings.whoCanInviteParty;
      _settingWhoCanInviteAudio = initialHostSettings.whoCanInviteAudio;
      _settingWhoCanChat = initialHostSettings.whoCanChat;
      _settingBattleDuration = initialHostSettings.battleDuration;
      _configuredBattleDurationSec =
          initialHostSettings.battleDuration.round() * 60;
      if (widget.isHost) {
        _muted = initialHostSettings.muted;
        _cameraOn = initialHostSettings.cameraOn;
        _isMirrored = initialHostSettings.isMirrored;
        _isFrontCamera = initialHostSettings.isFrontCamera;
      }
      if (!widget.isHost) {
        _battleLeftScore = 100;
        _battleRightScore = 200;
        if (_room.zegoRoomId.isEmpty) {
          _ready = true;
        }
      }
    }
    _burstAnim = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1600),
    );
    _demoVideo = VideoPlayerController.asset('assets/videos/live_demo.mp4')
      ..initialize().then((_) {
        _demoVideo!.setLooping(true);
        _demoVideo!.setVolume(0);
        _demoVideo!.play();
        if (mounted) setState(() {});
      }).catchError((_) {});
    unawaited(_keepScreenAwake(true));
    final initialMe = sl.isRegistered<ProfileRepository>()
        ? sl<ProfileRepository>().peekMine()
        : null;
    final initialAvatar = (initialMe?.data['avatarFileId'] as String?)?.trim();
    if (initialAvatar != null && initialAvatar.isNotEmpty) {
      _myAvatar = initialAvatar == 'koala'
          ? 'assets/images/koala_profile_cover.jpg'
          : initialAvatar;
    } else {
      _myAvatar = 'assets/images/koala_profile_cover.jpg';
    }
    final myAuth = (initialMe?.data['authId'] as String?)?.trim();
    if (myAuth != null && myAuth.isNotEmpty) {
      _authId = myAuth;
      _zegoUserId = sanitizeZegoUserId(myAuth);
    }
    _bootstrap();
    _fetchHostProfileIfNeeded();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_leaving) return;
    if (state == AppLifecycleState.resumed) {
      unawaited(_keepScreenAwake(true));
    } else if (state == AppLifecycleState.detached && widget.isHost) {
      unawaited(_endRoomQuietly());
    }
  }

  Future<void> _endRoomQuietly() async {
    try {
      await _liveRepo.endRoom(_room.id);
    } catch (_) {}
  }

  Future<void> _keepScreenAwake(bool on) async {
    try {
      if (on) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (e) {
      debugPrint('live wakelock failed: $e');
    }
  }

  Future<void> _bootstrap() async {
    _seedDemoComments();
    final hostKey = _room.hostId.isNotEmpty
        ? _room.hostId
        : (_room.id.isNotEmpty ? _room.id : 'host');
    unawaited(() async {
      try {
        final isF = await ref
            .read(followingMapProvider.notifier)
            .check(hostKey);
        if (mounted) setState(() => _following = isF);
      } catch (_) {}
    }());
    unawaited(_loadCatalog());
    _listenComments();
    _listenRoom();
    unawaited(_refreshRace());
    _raceTick = Timer.periodic(Duration(seconds: 1), (_) {
      if (!mounted || _leaving) return;
      final race = _race;
      if (race != null && race.isActive) {
        if (race.remaining() == Duration.zero) {
          unawaited(_endRaceIfNeeded());
          if (mounted) setState(() => _battleActive = false);
        } else {
          setState(() {});
        }
      } else if (_battleActive) {
        if (_battleSecondsRemaining > 0) {
          setState(() {
            _battleSecondsRemaining--;
            if (_battleSecondsRemaining == 0) {
              _battleActive = false;
            }
          });
        }
      } else if (!widget.isHost) {
        if (_creatorDemoBattleSeconds > 0) {
          setState(() {
            _creatorDemoBattleSeconds--;
            if (_creatorDemoBattleSeconds == 0) {
              _creatorDemoBattleSeconds = 180;
            }
          });
        }
      }
    });
    await _startEngine(sl<ProfileRepository>().loadMyProfile());
  }

  void _seedDemoComments() {
    if (_comments.isEmpty) {
      _comments.addAll([
        _Comment(
          'Sophie',
          'Amazing stream! ✨',
          id: 'c1',
          avatar: 'assets/images/live/live_host_01.jpg',
        ),
        _Comment(
          'Leo',
          'Love the energy here 🔥',
          id: 'c2',
          avatar: 'assets/images/live/live_host_02.jpg',
        ),
        _Comment(
          'Mia',
          'Hello everyone! 👋',
          id: 'c3',
          avatar: 'assets/images/live/live_host_03.jpg',
        ),
        _Comment(
          'Lucas',
          'Greetings from Italy 🇮🇹',
          id: 'c4',
          avatar: 'assets/images/live/live_host_05.jpg',
        ),
        _Comment(
          'Elena',
          'So cool! 🌟',
          id: 'c5',
          avatar: 'assets/images/live/live_host_04.jpg',
        ),
      ]);
    }
    _simChatTimer?.cancel();
    _simChatTimer = Timer.periodic(Duration(seconds: 6), (_) {
      if (!mounted || _leaving) return;
      final candidates = [
        ('Elena', 'So cool! 🌟', 'assets/images/live/live_host_04.jpg'),
        (
          'Lucas',
          'Greetings from Italy 🇮🇹',
          'assets/images/live/live_host_05.jpg',
        ),
        ('Chloe', 'Sent roses! 🌹', 'assets/images/live/live_host_06.jpg'),
        (
          'Dev',
          'Best stream tonight! 🔥',
          'assets/images/live/creator_media_01.jpg',
        ),
        ('Aisha', 'Hi host! ❤️', 'assets/images/live/creator_media_02.jpg'),
      ];
      final pick = candidates[DateTime.now().second % candidates.length];
      if (mounted) {
        setState(() {
          _upsertComment(
            _Comment(
              pick.$1,
              pick.$2,
              id: 'sim_${DateTime.now().millisecondsSinceEpoch}',
              avatar: pick.$3,
            ),
          );
        });
      }
    });
  }

  void _listenComments() {
    try {
      _commentSub = ref
          .read(liveRepositoryProvider)
          .subscribeComments(_room.id);
      _commentSub!.stream.listen((msg) {
        if (!mounted || _leaving) return;
        final payload = msg.payload;
        if ((payload['roomId'] as String?) != _room.id) return;
        final id = payload['\$id'] as String? ?? '';
        if (id.isEmpty) return;
        final text = filterLiveCommentText(
          (payload['text'] as String?)?.trim() ?? '',
        );
        final from =
            (payload['authorName'] as String?)?.trim().isNotEmpty == true
            ? (payload['authorName'] as String).trim()
            : 'AmoraLiv user';
        final rawAvatar =
            (payload['authorAvatarFileId'] as String?) ??
            (payload['avatarFileId'] as String?) ??
            (payload['avatar'] as String?) ??
            '';
        final avatar = rawAvatar.isNotEmpty
            ? rawAvatar
            : _realProfileImageFor(from);
        final userId = (payload['userId'] as String?) ?? '';
        if (text.isEmpty) return;
        final events = msg.events;
        setState(() {
          final idx = _comments.indexWhere((c) => c.id == id);
          if (idx >= 0) {
            _comments[idx] = _comments[idx].copyWith(
              text: text,
              pending: false,
              avatar: avatar.isNotEmpty ? avatar : _comments[idx].avatar,
              userId: userId.isNotEmpty ? userId : _comments[idx].userId,
            );
          } else if (events.any((e) => e.contains('.create'))) {
            _upsertComment(
              _Comment(
                from,
                text,
                id: id,
                pending: false,
                avatar: avatar.isNotEmpty ? avatar : null,
                userId: userId.isNotEmpty ? userId : null,
              ),
            );
          }
        });
        if (isChatSafetyNotice(text) &&
            sanitizeZegoUserId((payload['userId'] as String?) ?? '') ==
                _zegoUserId) {
          unawaited(_broadcastCommentMod(id, from, text));
        }
      });
    } catch (e) {
      debugPrint('live comments realtime failed: $e');
    }
  }

  void _listenRoom() {
    try {
      _roomSub = ref.read(liveRepositoryProvider).subscribeRoom(_room.id);
      _roomSub!.stream.listen(
        (msg) {
          if (!mounted || _leaving) return;
          if (msg.payload['status'] == 'ended') {
            _onRoomClosed();
            return;
          }
          _applyRaceFromPayload(
            msg.payload['race'] ?? msg.payload['raceState'],
          );
        },
        onError: (e) {
          debugPrint('live room realtime failed: $e');
        },
      );
    } catch (e) {
      debugPrint('live room realtime failed: $e');
    }
  }

  Future<void> _refreshRace() async {
    try {
      final room = await ref.read(liveRepositoryProvider).getRoom(_room.id);
      if (!mounted) return;
      setState(() {
        _room = room;
        if (room.race != null) _race = room.race;
      });
    } catch (_) {}
  }

  CoinRace _withKeptAvatars(CoinRace next) {
    final prev = _race;
    if (prev == null) return next;
    final photos = {
      for (final r in prev.racers)
        if (r.avatarFileId.isNotEmpty) r.userId: r.avatarFileId,
    };
    if (photos.isEmpty) return next;
    return CoinRace(
      id: next.id,
      status: next.status,
      startedAt: next.startedAt,
      endsAt: next.endsAt,
      durationSec: next.durationSec,
      targetCoins: next.targetCoins,
      startedBy: next.startedBy,
      startedByName: next.startedByName,
      winnerId: next.winnerId,
      winnerName: next.winnerName,
      racers: [
        for (final r in next.racers)
          CoinRacer(
            userId: r.userId,
            displayName: r.displayName,
            avatarFileId: r.avatarFileId.isNotEmpty
                ? r.avatarFileId
                : (photos[r.userId] ?? ''),
            coins: r.coins,
          ),
      ],
    );
  }

  void _applyRace(CoinRace? race) {
    if (race == null || race.id.isEmpty || !mounted) return;
    final next = _withKeptAvatars(race);
    setState(() {
      _race = next;
      if (next.racers.isNotEmpty) {
        if (!widget.isHost) {
          _battleLeftScore = max(_battleLeftScore, next.racers[0].coins);
          if (next.racers.length > 1) {
            _battleRightScore = max(_battleRightScore, next.racers[1].coins);
          }
        } else {
          _battleLeftScore = next.racers[0].coins;
          if (next.racers.length > 1) {
            _battleRightScore = next.racers[1].coins;
          }
        }
      }
      if (next.isActive) {
        _battleActive = true;
        final stillValid =
            _giftRacerId != null &&
            _giftRacerId != _authId &&
            next.racers.any((r) => r.userId == _giftRacerId);
        if (!stillValid) {
          final others = next.racers.where(
            (r) => r.userId.isNotEmpty && r.userId != _authId,
          );
          _giftRacerId = others.isEmpty ? null : others.first.userId;
        }
      } else if (next.isEnded) {
        _battleActive = false;
      }
    });
  }

  void _applyRaceFromPayload(dynamic raw) {
    try {
      Map<String, dynamic>? map;
      if (raw is Map) {
        map = Map<String, dynamic>.from(raw);
      } else if (raw is String && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) map = Map<String, dynamic>.from(decoded);
      }
      if (map == null) return;
      _applyRace(CoinRace.fromJson(map));
    } catch (_) {}
  }

  Map<String, dynamic> _racePayload(CoinRace race) => {
    'id': race.id,
    'status': race.status,
    'startedAt': race.startedAt,
    'endsAt': race.endsAt,
    'durationSec': race.durationSec,
    'targetCoins': race.targetCoins,
    'startedBy': race.startedBy,
    'startedByName': race.startedByName,
    'winnerId': race.winnerId,
    'winnerName': race.winnerName,
    'racers': [
      for (final r in race.racers)
        {
          'userId': r.userId,
          'displayName': r.displayName,
          'avatarFileId': r.avatarFileId,
          'coins': r.coins,
        },
    ],
  };

  Future<void> _broadcastRace(CoinRace race) async {
    try {
      await ZegoExpressEngine.instance.sendBarrageMessage(
        _room.zegoRoomId,
        jsonEncode({'t': 'race', 'race': _racePayload(race)}),
      );
    } catch (_) {}
  }

  Future<void> _startBattleInstantly() async {
    if (_isBattleActive) return;
    setState(() {
      _battleActive = true;
      _battleSecondsRemaining = _configuredBattleDurationSec;
      _battleLeftScore = 0;
      _battleRightScore = 0;
      _racePanelOpen = false;
    });
    try {
      await _startRace(_configuredBattleDurationSec, _configuredTargetCoins);
    } catch (_) {}
  }

  Future<void> _startRace(int durationSec, int targetCoins) async {
    try {
      final race = await ref
          .read(liveRepositoryProvider)
          .startRace(
            _room.id,
            durationSec: durationSec,
            targetCoins: targetCoins,
          );
      if (!mounted) return;
      setState(() {
        _race = race;
        _racePanelOpen = false;
        _battleActive = true;
      });
      unawaited(_broadcastRace(race));
    } catch (e) {
      debugPrint('Battle start error (suppressed): $e');
    }
  }

  Future<void> _joinRace() async {
    if (_joiningRace) return;
    setState(() => _joiningRace = true);
    try {
      final race = await ref.read(liveRepositoryProvider).joinRace(_room.id);
      if (!mounted) return;
      _applyRace(race);
      unawaited(_broadcastRace(race));
    } catch (e) {
      debugPrint('Battle join error (suppressed): $e');
    } finally {
      if (mounted) setState(() => _joiningRace = false);
    }
  }

  Future<void> _endRaceIfNeeded() async {
    final race = _race;
    if (race == null || !race.isActive) return;
    try {
      final ended = await ref.read(liveRepositoryProvider).endRace(_room.id);
      if (!mounted) return;
      _applyRace(ended);
      unawaited(_broadcastRace(ended));
    } catch (_) {}
  }

  Future<void> _loadCatalog() async {
    try {
      final gifts = await ref.read(liveRepositoryProvider).catalog();
      if (mounted) setState(() => _gifts = gifts);
    } catch (_) {}
  }

  Future<bool> _requestMedia() async {
    final statuses = await [Permission.camera, Permission.microphone].request();
    return statuses.values.every((s) => s.isGranted);
  }

  String _loginError(int code) {
    return switch (code) {
      1000001 => 'ZEGO App ID is invalid. Rebuild with the console App ID.',
      1002001 => 'Already in a live room. Close it and try again.',
      1002033 ||
      1002056 ||
      1002066 => 'Live token was rejected. Check ZEGO App ID / Server Secret.',
      1002067 => 'Live token does not match this room.',
      1002055 => 'ZEGO App Sign does not match this App ID.',
      _ => 'Could not join live ($code).',
    };
  }

  Future<void> _failJoin(String message) async {
    if (_joinFailed || _leaving) return;
    _joinFailed = true;
    _leaving = true;
    _joinTimeout?.cancel();
    _heartbeat?.cancel();
    await _keepScreenAwake(false);
    if (widget.isHost) {
      try {
        await ref.read(liveRepositoryProvider).endRoom(_room.id);
      } catch (_) {}
    }
    try {
      await ZegoExpressEngine.instance.logoutRoom(_room.zegoRoomId);
    } catch (_) {}
    try {
      await ZegoExpressEngine.destroyEngine();
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    Navigator.pop(context);
  }

  void _bindZegoListeners() {
    final appSign = AppEnv.zegoAppSign.trim().toLowerCase();
    final useAppSign = RegExp(r'^[0-9a-f]{64}$').hasMatch(appSign);

    ZegoExpressEngine.onDebugError = (code, fn, info) {
      debugPrint('ZEGO live debug $code $fn $info');
    };
    ZegoExpressEngine.onPublisherStateUpdate = (streamID, state, errorCode, _) {
      debugPrint('ZEGO live publish $state err=$errorCode stream=$streamID');
      if (errorCode != 0 &&
          state == ZegoPublisherState.NoPublish &&
          mounted &&
          !_leaving) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Live stream error ($errorCode).')),
        );
      }
    };
    ZegoExpressEngine.onRoomTokenWillExpire = (roomID, _) async {
      if (_leaving || roomID != _room.zegoRoomId) return;
      if (useAppSign) return;
      try {
        final next = await sl<CallsRepository>().tokenForRoom(
          roomId: _room.zegoRoomId,
          kind: 'video',
        );
        await ZegoExpressEngine.instance.renewToken(
          _room.zegoRoomId,
          next.token,
        );
      } catch (e) {
        debugPrint('ZEGO live renewToken failed: $e');
      }
    };

    ZegoExpressEngine.onRoomStreamUpdate = (roomID, updateType, streamList, _) {
      if (_leaving || roomID != _room.zegoRoomId) return;
      if (updateType == ZegoUpdateType.Add) {
        for (final s in streamList) {
          if (s.streamID == _selfStreamId) continue;
          if (!_remoteStreams.contains(s.streamID)) {
            _remoteStreams.add(s.streamID);
          }
          _playRemote(s.streamID);
        }
        if (mounted) setState(() {});
      } else {
        for (final s in streamList) {
          _remoteStreams.remove(s.streamID);
          ZegoExpressEngine.instance.stopPlayingStream(s.streamID);
        }
        if (_featuredSlot != null && !_stageSlots.contains(_featuredSlot)) {
          _featuredSlot = null;
        }
        if (mounted) setState(() {});
      }
    };

    ZegoExpressEngine.onRoomUserUpdate = (roomID, updateType, userList) {
      if (_leaving || roomID != _room.zegoRoomId) return;
      final delta = userList.length;
      if (updateType == ZegoUpdateType.Add) {
        _viewers += delta;
      } else {
        _viewers = (_viewers - delta).clamp(1, 1 << 20);
      }
      if (mounted) setState(() {});
    };

    ZegoExpressEngine.onIMRecvBarrageMessage = (roomID, messages) {
      if (_leaving || roomID != _room.zegoRoomId) return;
      for (final m in messages) {
        _handlePayload(m.message, m.fromUser.userName);
      }
    };

    ZegoExpressEngine.onIMRecvCustomCommand = (roomID, fromUser, command) {
      if (_leaving || roomID != _room.zegoRoomId) return;
      _handleCommand(command, fromUser.userID, fromUser.userName);
    };

    ZegoExpressEngine.onRoomStateChanged =
        (roomID, reason, errorCode, _) async {
          if (_leaving || roomID != _room.zegoRoomId) return;
          debugPrint('ZEGO live room $reason err=$errorCode');
          if (reason == ZegoRoomStateChangedReason.Logined ||
              reason == ZegoRoomStateChangedReason.Reconnected) {
            await _configureMedia();
            if (_canPublish && _localViewId != -1) await _publish();
            _joinTimeout?.cancel();
            if (mounted) setState(() => _ready = true);
          } else if (reason == ZegoRoomStateChangedReason.LoginFailed ||
              reason == ZegoRoomStateChangedReason.KickOut) {
            await _failJoin(_loginError(errorCode));
          }
        };
  }

  Future<void> _startEngine([Future<dynamic>? profileF]) async {
    try {
      if (widget.isResumingFromPip) {
        _bindZegoListeners();
        _joinTimeout?.cancel();
        _startHeartbeat();
        if (mounted) setState(() => _ready = true);
        if (_canPublish && _localViewId != -1) {
          await _publish();
        }
        return;
      }

      if (_canPublish) {
        final granted = await _requestMedia();
        if (!granted) {
          await _failJoin('Camera and microphone are required to go live.');
          return;
        }
      }

      if (_room.zegoRoomId.isEmpty) {
        if (!widget.isHost) {
          _joinTimeout?.cancel();
          if (mounted) setState(() => _ready = true);
          _startHeartbeat();
          return;
        }
        await _failJoin('Live room is missing a ZEGO room ID.');
        return;
      }

      if (profileF != null) {
        try {
          final me = await profileF;
          final name = (me?.data['displayName'] as String?)?.trim();
          if (name != null && name.isNotEmpty) _displayName = name;
          final auth = (me?.data['authId'] as String?)?.trim();
          if (auth != null && auth.isNotEmpty) _authId = auth;
          final avatar = (me?.data['avatarFileId'] as String?)?.trim();
          if (avatar != null && avatar.isNotEmpty) _myAvatar = avatar;
        } catch (_) {}
      }

      final appSign = AppEnv.zegoAppSign.trim().toLowerCase();
      final useAppSign = RegExp(r'^[0-9a-f]{64}$').hasMatch(appSign);

      ZegoRoomCredentials creds;
      try {
        creds = await sl<CallsRepository>().tokenForRoom(
          roomId: _room.zegoRoomId,
          kind: 'video',
        );
      } catch (e) {
        if (useAppSign) {
          debugPrint('ZEGO token fetch failed, using AppSign direct auth: $e');
          final myId = _authId.isNotEmpty
              ? sanitizeZegoUserId(_authId)
              : 'host_${DateTime.now().millisecondsSinceEpoch % 1000000}';
          creds = ZegoRoomCredentials(
            token: '',
            appId: AppEnv.zegoAppId,
            userId: myId,
          );
        } else if (!widget.isHost) {
          debugPrint('Viewer ZEGO token fallback: $e');
          _joinTimeout?.cancel();
          if (mounted) setState(() => _ready = true);
          _startHeartbeat();
          return;
        } else {
          rethrow;
        }
      }

      _zegoUserId = creds.userId;
      if (_authId.isEmpty) _authId = creds.userId;
      final appId = creds.appId == 0 ? AppEnv.zegoAppId : creds.appId;
      if (appId == 0) {
        if (!widget.isHost) {
          _joinTimeout?.cancel();
          if (mounted) setState(() => _ready = true);
          _startHeartbeat();
          return;
        }
        await _failJoin(
          'ZEGO App ID is missing. Rebuild the app with dart_defines.',
        );
        return;
      }
      try {
        await ZegoExpressEngine.destroyEngine();
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 150));

      await ZegoExpressEngine.createEngineWithProfile(
        ZegoEngineProfile(
          appId,
          ZegoScenario.Broadcast,
          appSign: useAppSign ? appSign : null,
          enablePlatformView: true,
        ),
      );

      _bindZegoListeners();

      final user = ZegoUser(
        _zegoUserId,
        _displayName.trim().isEmpty ? _zegoUserId : _displayName,
      );
      // Always send the server Token04 (official production path). If this
      // project still uses App Sign-only auth, retry once with an empty token.
      Future<ZegoRoomLoginResult> loginWith(String token) {
        final config = ZegoRoomConfig.defaultConfig()
          ..isUserStatusNotify = true
          ..token = token;
        return ZegoExpressEngine.instance.loginRoom(
          _room.zegoRoomId,
          user,
          config: config,
        );
      }

      _joinTimeout?.cancel();
      _joinTimeout = Timer(Duration(seconds: 20), () {
        if (!_ready && mounted) {
          unawaited(
            _failJoin(
              'Could not connect to live. Check your connection and try again.',
            ),
          );
        }
      });

      var login = await loginWith(creds.token);
      if (login.errorCode == 1002001) {
        try {
          await ZegoExpressEngine.instance.logoutRoom();
        } catch (_) {}
        await Future<void>.delayed(Duration(milliseconds: 250));
        login = await loginWith(creds.token);
      }
      if (login.errorCode != 0 &&
          useAppSign &&
          creds.token.isNotEmpty &&
          {1002033, 1002056, 1002066, 1002067}.contains(login.errorCode)) {
        debugPrint('ZEGO live token login ${login.errorCode} - retry AppSign');
        login = await loginWith('');
      }
      if (login.errorCode != 0) {
        if (!widget.isHost) {
          debugPrint('Viewer ZEGO login fallback (${login.errorCode})');
          _joinTimeout?.cancel();
          if (mounted) setState(() => _ready = true);
          _startHeartbeat();
          return;
        }
        await _failJoin(_loginError(login.errorCode));
        return;
      }

      await _configureMedia();
      _joinTimeout?.cancel();
      if (mounted) setState(() => _ready = true);
      _startHeartbeat();
      unawaited(_playExistingStreams());
    } catch (e) {
      if (!widget.isHost) {
        debugPrint('Viewer live room fallback: $e');
        _joinTimeout?.cancel();
        if (mounted) setState(() => _ready = true);
        _startHeartbeat();
      } else {
        await _failJoin('Live room failed: $e');
      }
    }
  }

  Future<void> _configureMedia() async {
    try {
      await ZegoExpressEngine.instance.setVideoConfig(
        ZegoVideoConfig.preset(ZegoVideoConfigPreset.Preset360P),
      );
      await ZegoExpressEngine.instance.useFrontCamera(true);
      await ZegoExpressEngine.instance.enableCamera(_canPublish && _cameraOn);
      await ZegoExpressEngine.instance.muteMicrophone(_muted || !_canPublish);
      await ZegoExpressEngine.instance.mutePublishStreamAudio(
        _muted || !_canPublish,
      );
      await ZegoExpressEngine.instance.setAudioRouteToSpeaker(true);
    } catch (e) {
      debugPrint('ZEGO live media config failed: $e');
    }
  }

  Future<void> _playExistingStreams() async {
    try {
      final list = await ZegoExpressEngine.instance.getRoomStreamList(
        _room.zegoRoomId,
        ZegoRoomStreamListType.Play,
      );
      for (final s in list.playStreamList) {
        if (s.streamID == _selfStreamId) continue;
        if (!_remoteStreams.contains(s.streamID)) {
          _remoteStreams.add(s.streamID);
        }
        unawaited(_playRemote(s.streamID));
      }
      if (mounted && _remoteStreams.isNotEmpty) setState(() {});
    } catch (e) {
      debugPrint('ZEGO live stream list failed: ');
    }
  }

  Future<void> _publish() async {
    try {
      await ZegoExpressEngine.instance.enableCamera(_cameraOn);
      await ZegoExpressEngine.instance.muteMicrophone(_muted);
      await ZegoExpressEngine.instance.mutePublishStreamAudio(_muted);
      if (_localViewId != -1) {
        await ZegoExpressEngine.instance.startPreview(
          canvas: ZegoCanvas(_localViewId, viewMode: ZegoViewMode.AspectFill),
        );
      }
      await ZegoExpressEngine.instance.startPublishingStream(_selfStreamId);
    } catch (e) {
      debugPrint('live publish failed: ');
    }
  }

  Future<void> _playRemote(String streamId) async {
    final viewId = _remoteViews[streamId];
    try {
      if (viewId != null && viewId != -1) {
        await ZegoExpressEngine.instance.startPlayingStream(
          streamId,
          canvas: ZegoCanvas(viewId, viewMode: ZegoViewMode.AspectFill),
        );
      } else {
        await ZegoExpressEngine.instance.startPlayingStream(streamId);
      }
    } catch (e) {
      debugPrint('live play failed: ');
    }
  }

  void _startHeartbeat() {
    _heartbeat?.cancel();
    _heartbeat = Timer.periodic(const Duration(seconds: 15), (_) async {
      try {
        final ended = await _liveRepo.heartbeat(
          _room.id,
          viewerCount: _viewers,
        );
        if (ended) _onRoomClosed();
      } catch (_) {}
    });
  }

  /// The host ended or abandoned the room - viewers should not sit in it.
  void _onRoomClosed() {
    if (_leaving) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('This live has ended.')));
    unawaited(_leave());
  }

  void _upsertComment(_Comment next) {
    if (next.id.isNotEmpty) {
      final byId = _comments.indexWhere((c) => c.id == next.id);
      if (byId >= 0) {
        _comments[byId] = _comments[byId].copyWith(
          id: next.id,
          text: next.text,
          pending: next.pending,
          avatar: next.avatar ?? _comments[byId].avatar,
          userId: next.userId ?? _comments[byId].userId,
        );
        return;
      }
      final local = _comments.indexWhere(
        (c) =>
            c.id.startsWith('local_') &&
            c.from == next.from &&
            (c.text == next.text || isChatSafetyNotice(next.text)),
      );
      if (local >= 0) {
        _comments[local] = next.copyWith(
          avatar: next.avatar ?? _comments[local].avatar,
          userId: next.userId ?? _comments[local].userId,
        );
        return;
      }
    }
    _comments.add(next);
    if (_comments.length > 100) _comments.removeAt(0);
  }

  Future<void> _broadcastCommentMod(String id, String from, String text) async {
    try {
      await ZegoExpressEngine.instance.sendBarrageMessage(
        _room.zegoRoomId,
        jsonEncode({'t': 'comment_mod', 'id': id, 'from': from, 'text': text}),
      );
    } catch (_) {}
  }

  void _handlePayload(String raw, String fromName) {
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final t = j['t'] as String? ?? '';
      if (t == 'comment' || t == 'comment_mod') {
        final text = filterLiveCommentText(
          (j['text'] as String?)?.trim() ?? '',
        );
        if (text.isEmpty) return;
        final id = (j['id'] as String?) ?? '';
        final rawAvatar =
            (j['avatar'] as String?) ?? (j['avatarFileId'] as String?) ?? '';
        final avatar = rawAvatar.isNotEmpty
            ? rawAvatar
            : _realProfileImageFor((j['from'] as String?) ?? fromName);
        final userId = (j['userId'] as String?) ?? '';
        setState(() {
          _upsertComment(
            _Comment(
              (j['from'] as String?) ?? fromName,
              text,
              id: id,
              avatar: avatar.isNotEmpty ? avatar : null,
              userId: userId.isNotEmpty ? userId : null,
            ),
          );
        });
      } else if (t == 'like') {
        _spawnFloatingHeart();
      } else if (t == 'gift') {
        final cost =
            (j['cost'] as num?)?.toInt() ??
            (j['coinCost'] as num?)?.toInt() ??
            (j['coins'] as num?)?.toInt() ??
            20;
        final senderName = (j['from'] as String?) ?? fromName;
        final senderUid = (j['uid'] as String?) ?? fromName;
        final senderAvatar = j['avatar'] as String?;
        final giftName = (j['name'] as String?) ?? 'Gift';
        final giftEmoji =
            (j['emoji'] as String?) ??
            'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Party%20popper/3D/party_popper_3d.png';
        if (mounted) {
          setState(() {
            _diamondCount += cost;
            _recordGifter(
              userId: senderUid,
              name: senderName,
              avatar: senderAvatar,
              diamonds: cost,
              giftName: giftName,
              emoji: giftEmoji,
            );
          });
          ref
              .read(roomDiamondsMapProvider.notifier)
              .update((m) => {...m, _room.id: _diamondCount});
        }
        _showBurst(giftEmoji, giftName, senderName);
        if (j['race'] != null) _applyRaceFromPayload(j['race']);
      } else if (t == 'race') {
        _applyRaceFromPayload(j['race']);
      } else if (t == 'cohost_req' && widget.isHost) {
        final uid = (j['uid'] as String?) ?? fromName;
        final name = (j['from'] as String?) ?? fromName;
        _enqueueAsk(uid, name);
      } else if (t == 'cohost_ok' && !widget.isHost && !_onStage) {
        final uid = j['uid'] as String? ?? '';
        if (uid == _zegoUserId) unawaited(_becomeCohost());
      } else if (t == 'cohost_no' && !widget.isHost) {
        final uid = j['uid'] as String? ?? '';
        if (uid == _zegoUserId || uid.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('The host declined your request.')),
            );
          }
        }
      } else if (t == 'cohost_invite' && !widget.isHost && !_onStage) {
        final uid = j['uid'] as String? ?? '';
        if (uid.isEmpty || uid == _zegoUserId) {
          if (mounted) setState(() => _invitedByHost = true);
        }
      }
    } catch (_) {
      if (raw.trim().isEmpty) return;
      setState(() {
        _upsertComment(
          _Comment(
            fromName,
            filterLiveCommentText(raw),
            avatar: _realProfileImageFor(fromName),
          ),
        );
      });
    }
  }

  void _handleCommand(String command, String fromId, String fromName) {
    try {
      final j = jsonDecode(command) as Map<String, dynamic>;
      final t = j['t'] as String? ?? '';
      if (t == 'cohost_req' && widget.isHost) {
        final uid = (j['uid'] as String?) ?? fromId;
        final name = (j['from'] as String?) ?? fromName;
        _enqueueAsk(uid.isNotEmpty ? uid : fromId, name);
      } else if (t == 'cohost_ok' && !widget.isHost && !_onStage) {
        final uid = j['uid'] as String? ?? '';
        if (uid == _zegoUserId) unawaited(_becomeCohost());
      } else if (t == 'cohost_no' && !widget.isHost) {
        final uid = j['uid'] as String? ?? '';
        if (uid == _zegoUserId || uid.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('The host declined your request.')),
            );
          }
        }
      } else if (t == 'cohost_invite' && !widget.isHost && !_onStage) {
        final uid = j['uid'] as String? ?? '';
        if (uid.isEmpty || uid == _zegoUserId) {
          if (mounted) setState(() => _invitedByHost = true);
        }
      }
    } catch (_) {}
  }

  void _recordGifter({
    required String userId,
    required String name,
    String? avatar,
    required int diamonds,
    String? giftName,
    String? emoji,
  }) {
    final cleanName = name.trim().isEmpty ? 'Viewer' : name.trim();
    final cleanUid = userId.trim();
    final existingIndex = _sessionGifters.indexWhere(
      (g) =>
          (cleanUid.isNotEmpty && g.userId == cleanUid) || g.name == cleanName,
    );
    if (existingIndex >= 0) {
      final existing = _sessionGifters[existingIndex];
      existing.diamonds += diamonds;
    } else {
      _sessionGifters.add(
        _StreamGifterItem(
          userId: cleanUid,
          name: cleanName,
          avatar: avatar,
          diamonds: diamonds,
          lastGiftName: giftName,
          lastGiftEmoji: emoji,
        ),
      );
    }
    _sessionGifters.sort((a, b) => b.diamonds.compareTo(a.diamonds));
  }

  void _showBurst(String emoji, String name, String from) {
    if (!mounted || _leaving) return;
    _burstAnim.reset();
    setState(() => _burst = _GiftBurst(emoji, name, from));
    _burstAnim.forward().whenComplete(() {
      if (mounted) setState(() => _burst = null);
    });
  }

  void _openCommentInput() {
    setState(() {
      _isCommenting = true;
      _giftPickerOpen = false;
      _racePanelOpen = false;
    });
    _commentFocus.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _commentFocus.requestFocus();
      }
    });
  }

  void _closeCommentInput() {
    _commentFocus.unfocus();
    if (mounted) {
      setState(() {
        _isCommenting = false;
      });
    }
  }

  Future<void> _toggleFollowHost() async {
    final hostKey = _room.hostId.isNotEmpty
        ? _room.hostId
        : (_room.id.isNotEmpty ? _room.id : 'host');
    final wasFollowing = ref.read(followingMapProvider)[hostKey] ?? _following;
    final next = !wasFollowing;
    setState(() {
      _following = next;
    });

    await ref.read(followingMapProvider.notifier).toggle(hostKey);
  }

  void _openHostProfile() {
    final hostKey = _room.hostId.isNotEmpty
        ? _room.hostId
        : (_room.id.isNotEmpty ? _room.id : 'host');
    final isFollowingHost =
        ref.read(followingMapProvider)[hostKey] ?? _following;
    ref
        .read(followingMapProvider.notifier)
        .seedStatus(hostKey, isFollowingHost);
    final topInset = MediaQuery.of(context).padding.top;
    setState(() {
      _creatorProfileOpen = true;
    });
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.15),
      builder: (ctx) => LiveCreatorProfileSheet(
        room: _room,
        topPadding: topInset,
        isFollowing: isFollowingHost,
        onToggleFollow: _toggleFollowHost,
        onShare: _shareLiveRoom,
        onOpenBecomeAFan: () {
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) _openBecomeAFan();
          });
        },
        onOpenMessage: () async {
          Navigator.of(ctx).pop();
          try {
            await sl<ChatRepository>().openThreadWith(
              hostKey,
              displayName: _room.hostName,
            );
            if (!mounted) return;
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ChatThreadScreen(
                  otherDisplayName: _room.hostName,
                  otherAuthId: hostKey,
                ),
              ),
            );
          } catch (_) {
            _openCommentInput();
          }
        },
        onSendRose: () {
          Navigator.of(ctx).pop();
          _openGifts(racerId: hostKey);
        },
        onClose: () => Navigator.of(ctx).pop(),
      ),
    ).whenComplete(() {
      if (mounted) {
        setState(() {
          _creatorProfileOpen = false;
        });
      }
    });
  }

  void _openCommenterProfile(_Comment c) {
    if (c.isSafety) return;
    _closeCommentInput();

    final commenterId = (c.userId != null && c.userId!.isNotEmpty)
        ? c.userId!
        : (c.from == _room.hostName && _room.hostId.isNotEmpty
              ? _room.hostId
              : (c.id.isNotEmpty
                    ? 'commenter_${c.id}'
                    : 'user_${c.from.toLowerCase()}'));
    final isFollowing = ref.read(followingMapProvider)[commenterId] ?? false;
    ref
        .read(followingMapProvider.notifier)
        .seedStatus(commenterId, isFollowing);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileViewScreen(
          authId: commenterId,
          displayName: c.from,
          initialFollowing: isFollowing,
          avatarUrl: (c.avatar != null && c.avatar!.isNotEmpty)
              ? c.avatar
              : null,
        ),
      ),
    );
  }

  void _openGiftersAndViewers({int initialTab = 0}) {
    if (!mounted) return;
    showGeneralDialog(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.55),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (ctx, anim1, anim2) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: Colors.transparent,
            child: SizedBox(
              width: MediaQuery.of(ctx).size.width * 0.84,
              height: double.infinity,
              child: GiftersViewersSheet(
                duration: _streamDuration,
                viewersCount: _viewers,
                diamondsCount: _diamondCount,
                giftersCount: _sessionGifters.length,
                initialTab: initialTab,
              ),
            ),
          ),
        );
      },
      transitionBuilder: (ctx, anim1, anim2, child) {
        final curved = CurvedAnimation(
          parent: anim1,
          curve: Curves.easeOutCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
  }

  Future<void> _openBattleLive({
    required String userId,
    required String name,
    String? avatar,
  }) async {
    if (userId.isEmpty) return;

    // If tapping the current live creator whose room we are already in:
    final currentHostId = _room.hostId.isNotEmpty
        ? _room.hostId
        : 'host_creator';
    if (userId == currentHostId ||
        (userId == _room.id && _room.id.isNotEmpty) ||
        (name.toLowerCase() == _room.hostName.toLowerCase() &&
            _room.hostName.isNotEmpty)) {
      _openHostProfile();
      return;
    }

    // If this room was opened from a previous live room, and the user taps the previous host's profile:
    if (widget.parentRoom != null) {
      final parentHostId = widget.parentRoom!.hostId.isNotEmpty
          ? widget.parentRoom!.hostId
          : 'host_creator';
      if (userId == parentHostId ||
          userId == widget.parentRoom!.id ||
          name.toLowerCase() == widget.parentRoom!.hostName.toLowerCase()) {
        await _handleBack();
        return;
      }
    }

    // Pause current stream playback before opening next live
    _demoVideo?.pause();
    try {
      await ZegoExpressEngine.instance.muteAllPlayStreamAudio(true);
    } catch (_) {}

    LiveRoom? targetRoom;
    try {
      final res = await ref.read(liveRepositoryProvider).listRooms(limit: 20);
      targetRoom = res.rooms.cast<LiveRoom?>().firstWhere(
        (r) =>
            r != null &&
            (r.hostId == userId ||
                (r.hostName.isNotEmpty &&
                    r.hostName.toLowerCase() == name.toLowerCase())),
        orElse: () => null,
      );
    } catch (_) {}

    if (targetRoom == null) {
      final fallbackAvatar = (avatar != null && avatar.isNotEmpty)
          ? avatar
          : 'assets/images/live/battle_opponent_sample.jpg';

      targetRoom = LiveRoom(
        id: 'battle_live_${userId.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_')}',
        hostId: userId,
        hostName: name,
        hostAvatarFileId: '',
        avatarAsset: fallbackAvatar,
        assetFallback: fallbackAvatar,
        title: '$name\'s Live Battle',
        mode: 'battle',
        status: 'live',
        zegoRoomId: '',
        viewerCount: 1850 + (name.hashCode.abs() % 1400),
        coHostIds: [_room.hostId.isNotEmpty ? _room.hostId : 'host_creator'],
        startedAt: DateTime.now()
            .subtract(const Duration(minutes: 15))
            .toIso8601String(),
        diamondCount: 22400 + (name.hashCode.abs() % 8500),
      );
    }

    if (!mounted) return;

    await Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (context, animation, secondaryAnimation) => LiveRoomScreen(
          room: targetRoom!,
          isHost: false,
          parentRoom: _room,
          onBack: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            ),
            child: child,
          );
        },
      ),
    );

    // Resumed back in this live room (the last live)
    if (mounted) {
      LiveMiniPlayerService.instance.registerActiveLiveStream(
        room: _room,
        rooms: [_room],
        currentIndex: 0,
      );
      _demoVideo?.play();
      if (!_speakerMuted) {
        try {
          await ZegoExpressEngine.instance.muteAllPlayStreamAudio(false);
        } catch (_) {}
      }
      setState(() {});
    }
  }

  Widget _buildTopBattleBar() {
    final rawCreatorAvatar = _resolveCreatorAvatar().trim();
    String hostPhoto;
    if (rawCreatorAvatar.startsWith('http://') ||
        rawCreatorAvatar.startsWith('https://')) {
      hostPhoto = rawCreatorAvatar;
    } else if (rawCreatorAvatar.startsWith('assets/')) {
      hostPhoto = rawCreatorAvatar;
    } else if (rawCreatorAvatar.startsWith('/') ||
        rawCreatorAvatar.contains(r':\') ||
        File(rawCreatorAvatar).existsSync()) {
      hostPhoto = rawCreatorAvatar;
    } else if (rawCreatorAvatar.isNotEmpty) {
      final url = ref
          .read(socialRepositoryProvider)
          .avatarUrl(rawCreatorAvatar);
      hostPhoto = url.isNotEmpty
          ? url
          : _realProfileImageFor(
              _room.hostName.isNotEmpty ? _room.hostName : 'creator',
            );
    } else {
      hostPhoto = _realProfileImageFor(
        _room.hostName.isNotEmpty ? _room.hostName : 'creator',
      );
    }

    String rightId = 'creator_opponent_alex';
    String rightName = 'Alex Vance';
    String rightAvatar = 'assets/images/live/battle_opponent_sample.jpg';
    int leftCoins = _battleLeftScore;
    int rightCoins = _battleRightScore;

    if (widget.parentRoom != null) {
      // In opened opponent's live: right side is the last live host
      rightId = widget.parentRoom!.hostId.isNotEmpty
          ? widget.parentRoom!.hostId
          : 'host_creator';
      rightName = widget.parentRoom!.hostName.isNotEmpty
          ? widget.parentRoom!.hostName
          : 'Host';
      rightAvatar =
          widget.parentRoom!.avatarAsset ??
          widget.parentRoom!.assetFallback ??
          'assets/images/live/live_host_01.jpg';
      leftCoins = 200;
      rightCoins = 100;
    } else {
      final race = _race;
      if (race != null && race.racers.isNotEmpty && widget.isHost) {
        leftCoins = race.racers[0].coins;
        if (race.racers.length > 1) {
          rightId = race.racers[1].userId;
          rightName = race.racers[1].displayName;
          if (race.racers[1].avatarFileId.isNotEmpty) {
            rightAvatar = ref
                .read(liveRepositoryProvider)
                .avatarUrl(race.racers[1].avatarFileId);
          }
          rightCoins = race.racers[1].coins;
        }
      } else if (_room.coHostIds.isNotEmpty) {
        rightId = _room.coHostIds.first;
        rightName = 'Co-Host';
      }

      if (!widget.isHost) {
        if (_battleLeftScore == 0 && _battleRightScore == 0) {
          _battleLeftScore = 100;
          _battleRightScore = 200;
        }
        leftCoins = _battleLeftScore;
        rightCoins = _battleRightScore;
      }
    }

    return RepaintBoundary(
      child: LiveBattleBar(
        battleTime: _formattedBattleTime(),
        leftUserId: _room.hostId.isNotEmpty ? _room.hostId : 'host_creator',
        leftDisplayName: _room.hostName.isNotEmpty ? _room.hostName : 'Host',
        leftAvatarUrl: hostPhoto.isNotEmpty ? hostPhoto : null,
        leftScore: leftCoins,
        rightUserId: rightId,
        rightDisplayName: rightName,
        rightAvatarUrl: rightAvatar,
        rightScore: rightCoins,
        contributorUserId: 'supporter_lucas_42',
        contributorDisplayName: 'Lucas',
        contributorAvatarUrl: 'assets/images/live/live_host_05.jpg',
        onOpenProfile: ({required userId, required name, avatar}) {
          _openBattleLive(userId: userId, name: name, avatar: avatar);
        },
      ),
    );
  }

  String _formattedBattleTime() {
    final race = _race;
    final int sec;
    if (race != null && race.isActive) {
      sec = race.remaining().inSeconds;
    } else if (_battleActive && _battleSecondsRemaining > 0) {
      sec = _battleSecondsRemaining;
    } else if (!widget.isHost) {
      sec = _creatorDemoBattleSeconds;
    } else {
      sec = _battleSecondsRemaining;
    }
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _openBecomeAFan() {
    _demoVideo?.pause();
    setState(() {
      _showCreatorThumbnailFanOverlay = true;
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.28),
      builder: (fanCtx) => BecomeAFanSheet(
        room: _room,
        onBecomeFan: (plan) {
          showFanSubscriptionPayModal(
            context: fanCtx,
            room: _room,
            plan: plan,
            onPaymentComplete: () {
              Navigator.of(fanCtx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Congratulations! You are now a ${plan.title} of ${_room.hostName}! 🎉',
                  ),
                  backgroundColor: const Color(0xFF936CE0),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          );
        },
      ),
    ).whenComplete(() {
      if (mounted) {
        setState(() {
          _showCreatorThumbnailFanOverlay = false;
        });
        _demoVideo?.play();
      }
    });
  }

  Future<void> _shareLiveRoom() async {
    try {
      final host = _room.hostName.trim().isNotEmpty
          ? _room.hostName.trim()
          : 'creator';
      final title = _room.title.trim().isNotEmpty
          ? ' "${_room.title.trim()}"'
          : '';
      final text =
          'Watch $host live on AmoraLiv$title! Join the stream now: https://amoraliv.app/live/${_room.id}';
      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? (box.localToGlobal(Offset.zero) & box.size)
          : null;
      await SharePlus.instance.share(
        ShareParams(
          text: text,
          subject: 'Join $host on AmoraLiv Live',
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      debugPrint('Share live room error: $e');
    }
  }

  Future<void> _onHostChatTap() async {
    if (_isCommenting) {
      _closeCommentInput();
    }
    final isPipOn = await PipPermissionService.isPipModeEnabled();
    if (isPipOn && mounted) {
      _isTransitioningToPip = true;
      await LiveMiniPlayerService.instance.showMiniPlayer(
        context: context,
        room: _room,
        rooms: [_room],
        currentIndex: 0,
        isHost: true,
        popCurrentRoute: false,
      );
      if (mounted) {
        ref.read(homeTabIndexProvider.notifier).state = 4;
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          await Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const HistoryScreen()));
        }
      }
    } else if (mounted) {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const HistoryScreen()));
    }
  }

  Future<void> _sendComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    _commentCtrl.clear();
    final myCurrentAvatar =
        _myAvatar ??
        (sl.isRegistered<ProfileRepository>()
            ? (sl<ProfileRepository>().peekMine()?.data['avatarFileId']
                      as String?)
                  ?.trim()
            : null);
    if (myCurrentAvatar != null && myCurrentAvatar.isNotEmpty) {
      _myAvatar = myCurrentAvatar;
    } else {
      _myAvatar ??= _realProfileImageFor(_displayName);
    }
    final localId = 'local_${DateTime.now().millisecondsSinceEpoch}';
    final shown = filterLiveCommentText(text);
    setState(() {
      _upsertComment(
        _Comment(
          _displayName,
          shown,
          id: localId,
          pending: false,
          avatar: _myAvatar,
          userId: _authId,
        ),
      );
    });

    // Broadcast barrage message via Zego so other users on stream see it
    try {
      if (_room.zegoRoomId.isNotEmpty) {
        await ZegoExpressEngine.instance.sendBarrageMessage(
          _room.zegoRoomId,
          jsonEncode({
            't': 'comment',
            'id': localId,
            'from': _displayName,
            'text': shown,
            'avatar': _myAvatar ?? '',
            'userId': _authId,
          }),
        );
      }
    } catch (_) {}

    // Persist comment to backend
    try {
      final sent = await ref
          .read(liveRepositoryProvider)
          .comment(_room.id, text);
      final serverText = filterLiveCommentText(sent.text);
      if (!mounted) return;
      setState(() {
        final idx = _comments.indexWhere((c) => c.id == localId);
        if (idx >= 0) {
          _comments[idx] = _comments[idx].copyWith(
            id: sent.id.isEmpty ? localId : sent.id,
            text: serverText,
            pending: false,
          );
        }
      });
    } catch (e) {
      debugPrint('Comment server sync note: $e');
      final modMsg = moderationBlockedMessage(e);
      if (modMsg.toLowerCase().contains('blocked') ||
          modMsg.toLowerCase().contains('inappropriate')) {
        if (!mounted) return;
        setState(() {
          _comments.removeWhere((c) => c.id == localId);
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(moderationBlockedMessage(e))));
      }
    }
  }

  String? _giftTarget({String? preferred}) {
    final race = _race;
    if (race == null || !race.isActive) return preferred;
    final others = race.racers.where(
      (r) => r.userId.isNotEmpty && r.userId != _authId,
    );
    if (preferred != null &&
        preferred != _authId &&
        race.racers.any((r) => r.userId == preferred)) {
      return preferred;
    }
    if (_giftRacerId != null &&
        _giftRacerId != _authId &&
        race.racers.any((r) => r.userId == _giftRacerId)) {
      return _giftRacerId;
    }
    return others.isEmpty ? null : others.first.userId;
  }

  void _openGifts({String? racerId}) {
    final race = _race;
    if (widget.isHost && race?.isActive != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Hosts receive gifts - viewers send them.')),
      );
      return;
    }
    if (race?.isActive == true) {
      _giftRacerId = _giftTarget(preferred: racerId);
    }
    _commentFocus.unfocus();
    setState(() => _giftPickerOpen = true);
  }

  Future<void> _sendGift(LiveGift gift) async {
    final cost = (gift.coinCost > 0 ? gift.coinCost : 10);
    setState(() {
      _giftPickerOpen = false;
      _diamondCount += cost;
      if (!widget.isHost && _battleLeftScore == 0 && _battleRightScore == 0) {
        _battleLeftScore = 100;
        _battleRightScore = 200;
      }
      _battleLeftScore += cost;
      _recordGifter(
        userId: _authId,
        name: _displayName.isNotEmpty ? _displayName : 'You',
        avatar: _myAvatar,
        diamonds: cost,
        giftName: gift.name,
        emoji: gift.emoji,
      );
    });
    ref
        .read(roomDiamondsMapProvider.notifier)
        .update((m) => {...m, _room.id: _diamondCount});
    _showBurst(gift.emoji, gift.name, 'You');
    try {
      final recipientId = _giftTarget();
      final sent = await ref
          .read(liveRepositoryProvider)
          .sendGift(_room.id, gift.id, recipientId: recipientId);
      WalletRefreshBridge.bump();
      if (!mounted || _leaving) return;
      if (sent.race != null) _applyRace(sent.race);
      try {
        await ZegoExpressEngine.instance.sendBarrageMessage(
          _room.zegoRoomId,
          jsonEncode({
            't': 'gift',
            'emoji': sent.emoji,
            'name': sent.name,
            'from': sent.senderName,
            'cost': sent.coinCost,
            if (sent.race != null) 'race': _racePayload(sent.race!),
          }),
        );
      } catch (_) {}
    } catch (_) {}
  }

  void _enqueueAsk(String uid, String name) {
    if (uid.isEmpty) return;
    if (_pendingAsks.any((a) => a.uid == uid)) return;
    if (_stageFull) {
      unawaited(_sendStageSignal('cohost_no', uid));
      return;
    }
    if (mounted) {
      setState(() => _pendingAsks.add(_StageAsk(uid, name)));
    }
  }

  Future<void> _sendStageSignal(String t, String uid) async {
    final payload = jsonEncode({'t': t, 'uid': uid, 'from': _displayName});
    try {
      await ZegoExpressEngine.instance.sendCustomCommand(
        _room.zegoRoomId,
        payload,
        [],
      );
    } catch (_) {}
    try {
      await ZegoExpressEngine.instance.sendBarrageMessage(
        _room.zegoRoomId,
        payload,
      );
    } catch (_) {}
  }

  Future<void> _becomeCohost() async {
    if (_onStage || _joiningStage) return;
    if (_stageFull && !_invitedByHost) {
      if (mounted) {
        setState(() {
          _invitedByHost = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('This live is full (4 people).')),
        );
      }
      return;
    }
    setState(() => _joiningStage = true);
    try {
      final granted = await _requestMedia();
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Camera and microphone are required to join the stage.',
              ),
            ),
          );
        }
        return;
      }
      await ref.read(liveRepositoryProvider).joinStage(_room.id);
      if (!mounted) return;
      setState(() {
        _onStage = true;
        _invitedByHost = false;
      });
      await _configureMedia();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_leaving) unawaited(_publish());
      });
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            msg.contains('stage_full')
                ? 'This live is full (4 people).'
                : 'Could not join the stage.',
          ),
        ),
      );
      setState(() {
        _invitedByHost = false;
      });
    } finally {
      if (mounted) setState(() => _joiningStage = false);
    }
  }

  Future<void> _acceptAsk(_StageAsk ask) async {
    setState(() => _pendingAsks.removeWhere((a) => a.uid == ask.uid));
    if (_stageFull) {
      await _sendStageSignal('cohost_no', ask.uid);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Stage is full (4 people).')));
      }
      return;
    }
    await _sendStageSignal('cohost_ok', ask.uid);
  }

  Future<void> _declineAsk(_StageAsk ask) async {
    setState(() => _pendingAsks.removeWhere((a) => a.uid == ask.uid));
    await _sendStageSignal('cohost_no', ask.uid);
  }

  Future<void> _acceptHostInvite() async {
    setState(() => _invitedByHost = false);
    await _becomeCohost();
  }

  Future<void> _declineHostInvite() async {
    setState(() => _invitedByHost = false);
  }

  Future<void> _onHostInvitedUser(LiveUserHit u) async {
    await _sendStageSignal('cohost_invite', sanitizeZegoUserId(u.authId));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Invited ${u.displayName}.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _toggleMute() async {
    final nextMuted = !_muted;
    setState(() => _muted = nextMuted);
    ref.read(liveHostSettingsProvider.notifier).updateMuted(nextMuted);
    try {
      await ZegoExpressEngine.instance.muteMicrophone(nextMuted);
      await ZegoExpressEngine.instance.mutePublishStreamAudio(nextMuted);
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
      await ZegoExpressEngine.instance.mutePublishStreamVideo(!nextCamera);
    } catch (e) {
      debugPrint('Error toggling camera: $e');
    }
  }

  Future<void> _toggleSpeaker() async {
    final next = !_speakerMuted;
    setState(() => _speakerMuted = next);
    try {
      await ZegoExpressEngine.instance.muteAllPlayStreamAudio(next);
    } catch (e) {
      debugPrint('Error toggling speaker: $e');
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

  Future<void> _leave() async {
    if (_leaving) return;
    _leaving = true;
    _simChatTimer?.cancel();
    _joinTimeout?.cancel();
    _heartbeat?.cancel();
    _raceTick?.cancel();
    if (widget.fastExitOnBack && !widget.isHost && widget.onBack != null) {
      try {
        unawaited(_demoVideo?.pause());
      } catch (_) {}
      unawaited(_cleanupAfterFastExit());
      if (mounted) {
        widget.onBack!();
      }
      return;
    }
    await _keepScreenAwake(false);
    try {
      if (widget.isHost) {
        await ref.read(liveRepositoryProvider).endRoom(_room.id);
      } else if (_onStage) {
        await ref.read(liveRepositoryProvider).leaveStage(_room.id);
      }
    } catch (_) {}
    try {
      await ZegoExpressEngine.instance.stopPublishingStream();
    } catch (_) {}
    try {
      await ZegoExpressEngine.instance.stopPreview();
    } catch (_) {}
    if (_localViewId != -1) {
      try {
        await ZegoExpressEngine.instance.destroyCanvasView(_localViewId);
      } catch (_) {}
      _localViewId = -1;
    }
    for (final viewId in _remoteViews.values) {
      try {
        await ZegoExpressEngine.instance.destroyCanvasView(viewId);
      } catch (_) {}
    }
    _remoteViews.clear();
    for (final streamId in List<String>.from(_remoteStreams)) {
      try {
        await ZegoExpressEngine.instance.stopPlayingStream(streamId);
      } catch (_) {}
    }
    try {
      if (_room.zegoRoomId.isNotEmpty) {
        await ZegoExpressEngine.instance.logoutRoom(_room.zegoRoomId);
      }
    } catch (_) {}
    try {
      if (widget.parentRoom == null) {
        await ZegoExpressEngine.destroyEngine();
      }
    } catch (_) {}
    if (mounted) {
      if (widget.onBack != null) {
        widget.onBack!();
      } else if (Navigator.of(context).canPop()) {
        Navigator.pop(context);
      }
    }
  }

  Future<void> _cleanupAfterFastExit() async {
    await _keepScreenAwake(false);
    if (_onStage) {
      try {
        await ref.read(liveRepositoryProvider).leaveStage(_room.id);
      } catch (_) {}
    }
    if (_room.zegoRoomId.isEmpty && _remoteStreams.isEmpty) {
      return;
    }
    for (final viewId in _remoteViews.values) {
      try {
        await ZegoExpressEngine.instance.destroyCanvasView(viewId);
      } catch (_) {}
    }
    _remoteViews.clear();
    for (final streamId in List<String>.from(_remoteStreams)) {
      try {
        await ZegoExpressEngine.instance.stopPlayingStream(streamId);
      } catch (_) {}
    }
    if (_room.zegoRoomId.isNotEmpty) {
      try {
        await ZegoExpressEngine.instance.logoutRoom(_room.zegoRoomId);
      } catch (_) {}
    }
    if (widget.parentRoom == null) {
      try {
        await ZegoExpressEngine.destroyEngine();
      } catch (_) {}
    }
  }

  Future<void> _handleBack() async {
    if (_streamEnded) {
      await _leave();
      return;
    }
    if (widget.parentRoom != null ||
        (widget.onBack != null && !widget.isHost)) {
      await _leave();
      return;
    }
    if (widget.isHost) {
      await _enterHostPip();
      return;
    }
    if (_isCommenting) {
      _closeCommentInput();
    }
    _isTransitioningToPip = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(PipPermissionService.pipPrefKey, true);
    } catch (_) {}

    if (!mounted) return;
    await LiveMiniPlayerService.instance.showMiniPlayer(
      context: context,
      room: _room,
      rooms: [_room],
      currentIndex: 0,
      isHost: false,
      popCurrentRoute: false,
      force: true,
    );

    if (mounted) {
      ref.read(homeTabIndexProvider.notifier).state = 0;
      final nav = navigatorKey.currentState;
      if (nav != null && nav.canPop()) {
        nav.popUntil((route) => route.isFirst);
      } else if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeShell()),
          (route) => false,
        );
      }
    }
  }

  Future<void> _endLiveAndShowEndedScreen() async {
    if (_streamEnded) return;
    _streamDurationTimer?.cancel();
    final now = DateTime.now();
    DateTime start = _streamStartTime ?? now;
    final parsedStart = DateTime.tryParse(_room.startedAt)?.toLocal();
    if (parsedStart != null &&
        !parsedStart.isAfter(now) &&
        now.difference(parsedStart).inDays < 1) {
      start = parsedStart;
    }
    final diff = now.difference(start);
    final duration = diff.isNegative
        ? const Duration(seconds: 1)
        : (diff.inSeconds == 0 ? const Duration(seconds: 1) : diff);

    // Freeze final metrics
    _finalViewers = _viewers;
    _finalDiamonds = _diamondCount;
    _streamDuration = duration;

    // Cancel live stream timers & tasks quietly
    _simChatTimer?.cancel();
    _joinTimeout?.cancel();
    _heartbeat?.cancel();
    _raceTick?.cancel();
    unawaited(_keepScreenAwake(false));

    try {
      await ref.read(liveRepositoryProvider).endRoom(_room.id);
    } catch (_) {}
    try {
      await ZegoExpressEngine.instance.stopPublishingStream();
    } catch (_) {}
    try {
      await ZegoExpressEngine.instance.stopPreview();
    } catch (_) {}
    if (_localViewId != -1) {
      try {
        await ZegoExpressEngine.instance.destroyCanvasView(_localViewId);
      } catch (_) {}
      _localViewId = -1;
    }

    if (mounted) {
      setState(() {
        _streamEnded = true;
      });
    }
  }

  String _formatStreamDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(d.inHours);
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  DecorationImage? _buildEndedBackgroundImage() {
    final avatar = _resolveCreatorAvatar().trim();
    if (avatar.startsWith('http://') || avatar.startsWith('https://')) {
      return DecorationImage(
        image: NetworkImage(avatar),
        fit: BoxFit.cover,
        colorFilter: ColorFilter.mode(
          Colors.black.withValues(alpha: 0.65),
          BlendMode.darken,
        ),
      );
    } else if (avatar.isNotEmpty) {
      return DecorationImage(
        image: AssetImage(avatar),
        fit: BoxFit.cover,
        colorFilter: ColorFilter.mode(
          Colors.black.withValues(alpha: 0.65),
          BlendMode.darken,
        ),
      );
    }
    return null;
  }

  Widget _buildStreamEndedScreen() {
    final remainingDiamonds = _finalDiamonds <= 0
        ? 3000
        : ((3000 - _finalDiamonds) > 0 ? (3000 - _finalDiamonds) : 3000);

    return Material(
      color: Colors.transparent,
      child: Stack(
        children: [
          // Background layer with dark purple tone and subtle blur
          Positioned.fill(child: Container(color: const Color(0xFF0F0B18))),
          Positioned.fill(
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: Container(
                decoration: BoxDecoration(image: _buildEndedBackgroundImage()),
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.2),
                  radius: 1.2,
                  colors: [
                    const Color(0xFF4A154B).withValues(alpha: 0.50),
                    const Color(0xFF0B0914).withValues(alpha: 0.96),
                  ],
                ),
              ),
            ),
          ),

          // Main scrollable content
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                children: [
                  // Top close 'X' button
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: TapBounce(
                        onTap: _leave,
                        child: Container(
                          width: 38,
                          height: 38,
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Title "Stream ended"
                  const Text(
                    'Stream ended',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Roboto',
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Accurate stats row: Viewers, Diamonds, Time
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Viewers count
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.remove_red_eye_rounded,
                            color: Colors.white,
                            size: 19,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            '$_finalViewers',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Roboto',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 28),

                      // Earned diamonds
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            '💎',
                            style: TextStyle(fontSize: 16, height: 1.1),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$_finalDiamonds',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Roboto',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 28),

                      // Stream duration (hh:mm:ss)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            _formatStreamDuration(_streamDuration),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Roboto',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),

                  if (_showMilestoneBanner) ...[
                    // Milestone / Reward Banner Card with ultra-transparent sheer style
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            const AmoraCoinIcon(size: 26),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'awesome, only 💎 $remainingDiamonds left to get rupees 100',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  fontFamily: 'Roboto',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TapBounce(
                              onTap: () {
                                setState(() {
                                  _showMilestoneBanner = false;
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFA22CC),
                                      Color(0xFF7E3AED),
                                    ],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: const Text(
                                  'OK',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'Roboto',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Middle Promotional Image Banner
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        'assets/images/live/stream_ended_banner.png',
                        width: double.infinity,
                        height: 135,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Bottom Gifters Section
                  const Text(
                    'Gifters',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Roboto',
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_sessionGifters.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'No gifters in this stream',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 14,
                          fontFamily: 'Roboto',
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          for (final g in _sessionGifters)
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.08),
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(
                                        0xFFFA22CC,
                                      ).withValues(alpha: 0.2),
                                      image:
                                          g.avatar != null &&
                                              g.avatar!.isNotEmpty
                                          ? DecorationImage(
                                              image: NetworkImage(g.avatar!),
                                              fit: BoxFit.cover,
                                            )
                                          : null,
                                    ),
                                    alignment: Alignment.center,
                                    child: g.avatar == null || g.avatar!.isEmpty
                                        ? Text(
                                            g.name.isNotEmpty
                                                ? g.name[0].toUpperCase()
                                                : '?',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          g.name,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            fontFamily: 'Roboto',
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        if (g.lastGiftName != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            'Sent ${g.lastGiftName}',
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.6,
                                              ),
                                              fontSize: 12,
                                              fontFamily: 'Roboto',
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text(
                                        '💎',
                                        style: TextStyle(
                                          fontSize: 13,
                                          height: 1.1,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${g.diamonds}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          fontFamily: 'Roboto',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    livePipRouteObserver.unsubscribe(this);
    LiveMiniPlayerService.instance
        .setLiveRouteState(this, mounted: false, isForeground: false);
    if (!_isTransitioningToPip) {
      LiveMiniPlayerService.instance.unregisterActiveLiveStream();
    }
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_keepScreenAwake(false));
    _simChatTimer?.cancel();
    _streamDurationTimer?.cancel();
    _heartbeat?.cancel();
    _joinTimeout?.cancel();
    _raceTick?.cancel();
    _commentSub?.close();
    _roomSub?.close();
    _commentCtrl.dispose();
    _commentFocus.dispose();
    _burstAnim.dispose();
    _demoVideo?.dispose();
    ZegoExpressEngine.onRoomStreamUpdate = null;
    ZegoExpressEngine.onRoomUserUpdate = null;
    ZegoExpressEngine.onIMRecvBarrageMessage = null;
    ZegoExpressEngine.onIMRecvCustomCommand = null;
    ZegoExpressEngine.onRoomStateChanged = null;
    ZegoExpressEngine.onPublisherStateUpdate = null;
    ZegoExpressEngine.onRoomTokenWillExpire = null;
    ZegoExpressEngine.onDebugError = null;
    if (!_leaving && !_isTransitioningToPip) {
      if (widget.isHost) unawaited(_endRoomQuietly());
      unawaited(() async {
        try {
          await ZegoExpressEngine.instance.logoutRoom();
        } catch (_) {}
        try {
          await ZegoExpressEngine.destroyEngine();
        } catch (_) {}
      }());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) {
          if (_invitePanelOpen) {
            setState(() => _invitePanelOpen = false);
            return;
          }
          if (_racePanelOpen) {
            setState(() => _racePanelOpen = false);
            return;
          }
          if (_giftPickerOpen) {
            setState(() => _giftPickerOpen = false);
            return;
          }
          if (_isCommenting) {
            _closeCommentInput();
            return;
          }
          if (_creatorProfileOpen) {
            setState(() => _creatorProfileOpen = false);
            return;
          }
          if (_streamEnded) {
            await _leave();
          } else {
            await _handleBack();
          }
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0A14),
        resizeToAvoidBottomInset: false,
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _toggleCleanMode,
          onDoubleTapDown: (details) =>
              _handleDoubleTapLike(details.localPosition),
          onDoubleTap: () {},
          onHorizontalDragStart: widget.isHost
              ? null
              : (details) {
                  _dragStartY = details.globalPosition.dy;
                },
          onHorizontalDragEnd: widget.isHost
              ? null
              : (details) {
                  final screenHeight = MediaQuery.sizeOf(context).height;
                  // Ignore swipe if user started drag over the bottom gifts row
                  if (_dragStartY > screenHeight - 130) {
                    return;
                  }
                  final velocity = details.primaryVelocity ?? 0;
                  if (velocity > 120) {
                    // Swiped right -> only gifts line shows, all other elements go
                    if (!_cleanMode) {
                      setState(() => _cleanMode = true);
                    }
                  } else if (velocity < -120) {
                    // Swiped left -> restore all UI
                    if (_cleanMode) {
                      setState(() => _cleanMode = false);
                    }
                  }
                },
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(child: _stage()),
              ValueListenableBuilder<bool>(
                valueListenable: PipPermissionService.isInNativePipMode,
                builder: (context, inNativePip, _) {
                  if (inNativePip || MediaQuery.sizeOf(context).width < 220) {
                    return _buildNativePipOverlay();
                  }
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      const IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0x66000000),
                                Color(0x00000000),
                                Color(0xCC000000),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (!_creatorProfileOpen) ...[
                        SafeArea(child: _overlay()),
                        Positioned(
                          right: 16,
                          bottom: 80,
                          width: 100,
                          height: 400,
                          child: RepaintBoundary(
                            child: IgnorePointer(
                              child: Stack(
                                alignment: Alignment.bottomCenter,
                                children: [
                                  for (final heart in _hearts)
                                    _FloatingHeartItem(
                                      heart: heart,
                                      onEnd: () {
                                        if (mounted) {
                                          setState(() {
                                            _hearts.removeWhere(
                                              (h) => h.key == heart.key,
                                            );
                                          });
                                        }
                                      },
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        RepaintBoundary(
                          child: IgnorePointer(
                            child: Stack(
                              children: [
                                for (final item in _tapHearts)
                                  _TapHeartWidget(
                                    key: item.key,
                                    heart: item,
                                    onEnd: () {
                                      if (mounted) {
                                        setState(() {
                                          _tapHearts.removeWhere(
                                            (h) => h.key == item.key,
                                          );
                                        });
                                      }
                                    },
                                  ),
                              ],
                            ),
                          ),
                        ),
                        if (_burst != null)
                          RepaintBoundary(child: _giftOverlay()),
                      ],
                      if (_giftPickerOpen)
                        GiftPickerPanel(
                          gifts: _gifts,
                          racers: _race?.isActive == true ? _race!.racers : [],
                          selectedRacerId: _giftRacerId,
                          myUserId: _authId,
                          onSelectRacer: (id) =>
                              setState(() => _giftRacerId = id),
                          onPick: _sendGift,
                          onClose: () =>
                              setState(() => _giftPickerOpen = false),
                        ),

                      IgnorePointer(
                        ignoring: _ready,
                        child: AnimatedOpacity(
                          opacity: _ready ? 0.0 : 1.0,
                          duration: const Duration(milliseconds: 600),
                          curve: Curves.easeInOutCubic,
                          child: Container(
                            color: const Color(0xEE0B0A14),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 3.2,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                            Colors.white,
                                          ),
                                      backgroundColor: Colors.white.withValues(
                                        alpha: 0.15,
                                      ),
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
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (_streamEnded)
                        Positioned.fill(child: _buildStreamEndedScreen()),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNativePipOverlay() {
    return Positioned.fill(
      child: Stack(
        fit: StackFit.expand,
        children: [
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
                    child:
                        (_room.avatarAsset != null &&
                            _room.avatarAsset!.isNotEmpty)
                        ? Image.asset(_room.avatarAsset!, fit: BoxFit.cover)
                        : Container(
                            color: const Color(0xFF2C2C2E),
                            alignment: Alignment.center,
                            child: Text(
                              _room.hostName.isNotEmpty
                                  ? _room.hostName[0].toUpperCase()
                                  : 'A',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    _room.hostName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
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
        ],
      ),
    );
  }

  Widget _buildCameraOffPlaceholder() {
    return Container(
      color: const Color(0xFF0D0C15),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.25),
                width: 2.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.6),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: _buildCreatorBadgeAvatar(size: 96),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x33000000),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.videocam_off_rounded,
                  color: Colors.white70,
                  size: 16,
                ),
                SizedBox(width: 6),
                Text(
                  'Camera is turned off',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontFamily: 'Roboto',
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stage() {
    if (!_ready) {
      return ColoredBox(color: Color(0xFF0B0A14));
    }
    final slots = _stageSlots;
    final main = _mainSlot;
    if (slots.isNotEmpty && main != null) {
      final thumbs = slots.where((s) => s != main).toList();
      return Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: _slotCanvas(main)),
          if (widget.isHost && main == _localSlot && !_cameraOn)
            Positioned.fill(child: _buildCameraOffPlaceholder()),
          if (thumbs.isNotEmpty)
            Positioned(
              top: 88,
              right: 10,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final slot in thumbs)
                    Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: TapBounce(
                        onTap: () => setState(() => _featuredSlot = slot),
                        child: Container(
                          width: 104,
                          height: 140,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.55),
                              width: 1.4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x66000000),
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _slotCanvas(slot),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      );
    }

    final fallbackAsset =
        _room.assetFallback ??
        (_room.avatarAsset ?? 'assets/images/live/explore_lake.jpg');
    if (_showCreatorThumbnailFanOverlay) {
      return Stack(
        fit: StackFit.expand,
        children: [
          _buildStageImage(fallbackAsset),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66000000),
                  Color(0x22000000),
                  Color(0x55000000),
                  Color(0xCC000000),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        if (widget.parentRoom == null &&
            _demoVideo != null &&
            _demoVideo!.value.isInitialized)
          SizedBox.expand(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _demoVideo!.value.size.width,
                height: _demoVideo!.value.size.height,
                child: VideoPlayer(_demoVideo!),
              ),
            ),
          )
        else
          _buildStageImage(fallbackAsset),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x66000000),
                Color(0x11000000),
                Color(0x33000000),
                Color(0xCC000000),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStageImage(String asset) {
    if (asset.startsWith('http://') || asset.startsWith('https://')) {
      return CachedNetworkImage(
        imageUrl: asset,
        fit: BoxFit.cover,
        errorWidget: (_, _, _) => const ColoredBox(color: Color(0xFF0B0A14)),
      );
    } else if (asset.startsWith('/') ||
        asset.contains(r':\') ||
        File(asset).existsSync()) {
      return Image.file(
        File(asset),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF0B0A14)),
      );
    }
    return Image.asset(
      asset,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const ColoredBox(color: Color(0xFF0B0A14)),
    );
  }

  Widget _slotCanvas(String slot) {
    if (slot == _localSlot) {
      return _ZegoCanvas(
        key: _canvasKey(slot),
        onViewCreated: (id) {
          _localViewId = id;
          if (_ready) unawaited(_publish());
        },
      );
    }
    return _ZegoCanvas(
      key: _canvasKey(slot),
      onViewCreated: (id) {
        _remoteViews[slot] = id;
        unawaited(_playRemote(slot));
      },
    );
  }

  Future<void> _flipCamera() async {
    _isFrontCamera = !_isFrontCamera;
    ref
        .read(liveHostSettingsProvider.notifier)
        .updateIsFrontCamera(_isFrontCamera);
    try {
      await ZegoExpressEngine.instance.useFrontCamera(_isFrontCamera);
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Flip camera error: $e');
    }
  }

  Future<void> _enterHostPip() async {
    if (!widget.isHost) return;
    if (_isCommenting) {
      _closeCommentInput();
    }
    _isTransitioningToPip = true;

    // Save full host live session state before minimizing
    LiveMiniPlayerService.instance.savedHostSession = LiveHostSessionCache(
      room: _room,
      comments: List.from(_comments),
      streamStartTime: _streamStartTime ?? DateTime.now(),
      viewers: _viewers,
      diamondCount: _diamondCount,
      battleActive: _battleActive,
      battleSecondsRemaining: _battleSecondsRemaining,
      battleLeftScore: _battleLeftScore,
      battleRightScore: _battleRightScore,
      cameraOn: _cameraOn,
      muted: _muted,
      isFrontCamera: _isFrontCamera,
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(PipPermissionService.pipPrefKey, true);
    } catch (_) {}

    if (!mounted) return;
    await LiveMiniPlayerService.instance.showMiniPlayer(
      context: context,
      room: _room,
      rooms: [_room],
      currentIndex: 0,
      isHost: true,
      popCurrentRoute: false,
      force: true,
    );

    if (mounted) {
      ref.read(homeTabIndexProvider.notifier).state = 0;
      final nav = navigatorKey.currentState;
      if (nav != null && nav.canPop()) {
        nav.popUntil((route) => route.isFirst);
      } else if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      } else if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeShell()),
          (route) => false,
        );
      }
    }
  }

  void _showHostMoreModal() {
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
                  padding: const EdgeInsets.only(top: 10, bottom: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Centered drag handle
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
                      const SizedBox(height: 20),
                      // Top row of 5 circular quick actions
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // 1. Microphone
                            _buildMoreCircleButton(
                              icon: _muted
                                  ? Icons.mic_off_rounded
                                  : Icons.mic_rounded,
                              onTap: () async {
                                await _toggleMute();
                                setModalState(() {});
                              },
                            ),
                            // 2. Speaker
                            _buildMoreCircleButton(
                              icon: _speakerMuted
                                  ? Icons.volume_off_rounded
                                  : Icons.volume_up_rounded,
                              onTap: () async {
                                await _toggleSpeaker();
                                setModalState(() {});
                              },
                            ),
                            // 3. Camera
                            _buildMoreCircleButton(
                              icon: _cameraOn
                                  ? Icons.videocam_rounded
                                  : Icons.videocam_off_rounded,
                              onTap: () async {
                                await _toggleCamera();
                                setModalState(() {});
                              },
                            ),
                            // 4. Switch Camera
                            _buildMoreCircleButton(
                              icon: Icons.cameraswitch_rounded,
                              onTap: () async {
                                await _flipCamera();
                                setModalState(() {});
                              },
                            ),
                            // 5. Mirror Video
                            _buildMoreCircleButton(
                              icon: Icons.flip_rounded,
                              onTap: () async {
                                await _toggleMirror();
                                setModalState(() {});
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Thin divider line
                      Divider(
                        color: Colors.white.withValues(alpha: 0.18),
                        height: 1,
                        thickness: 0.8,
                      ),
                      const SizedBox(height: 8),
                      // Vertical list items
                      _buildMoreListItem(
                        icon: Icons.share_rounded,
                        title: 'Share',
                        onTap: () {
                          Navigator.pop(ctx);
                          _shareLiveRoom();
                        },
                      ),
                      _buildMoreListItem(
                        icon: Icons.video_call_rounded,
                        title: 'Start 1:1',
                        onTap: () {
                          Navigator.pop(ctx);
                          _openHostInvitePanel();
                        },
                      ),
                      _buildMoreListItem(
                        icon: Icons.filter_rounded,
                        title: 'Filters',
                        onTap: () {
                          Navigator.pop(ctx);
                          _showLiveFiltersModal();
                        },
                      ),
                      _buildMoreListItem(
                        icon: Icons.admin_panel_settings_outlined,
                        title: 'Manage Admins',
                        onTap: () {
                          Navigator.pop(ctx);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ManageAdminsScreen(),
                            ),
                          );
                        },
                      ),
                      _buildMoreListItem(
                        icon: Icons.settings_outlined,
                        title: 'Settings',
                        onTap: () {
                          Navigator.pop(ctx);
                          _showLiveSettingsModal();
                        },
                      ),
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

  Widget _buildMoreCircleButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return TapBounce(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: const BoxDecoration(
          color: Color(0x2E000000),
          shape: BoxShape.circle,
        ),
        child: Center(child: Icon(icon, color: Colors.white, size: 24)),
      ),
    );
  }

  Widget _buildMoreListItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return TapBounce(
      onTap: onTap,
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(width: 18),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w400,
                fontFamily: 'Roboto',
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLiveFiltersModal() {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFF101012),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'FILTERS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    fontFamily: 'Roboto',
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildLiveFilterOption(
                      'Makeup',
                      'assets/images/live/filter_makeup.webp',
                    ),
                    _buildLiveFilterOption(
                      'Beauty',
                      'assets/images/live/filter_beauty.webp',
                    ),
                    _buildLiveFilterOption(
                      'Masks',
                      'assets/images/live/filter_masks.webp',
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildLiveFilterOption(
                      'Lighting',
                      'assets/images/live/filter_lighting.webp',
                    ),
                    const SizedBox(width: 72),
                    const SizedBox(width: 72),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLiveFilterOption(String title, String imageAsset) {
    return SizedBox(
      width: 72,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(
              imageAsset,
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(
                Icons.image_not_supported_outlined,
                color: Colors.white38,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              fontFamily: 'Roboto',
            ),
          ),
        ],
      ),
    );
  }

  void _showLiveSettingsModal() {
    final s = ref.read(liveHostSettingsProvider);
    _settingWhoCanSpeak = s.whoCanSpeak;
    _settingWhoCanInviteParty = s.whoCanInviteParty;
    _settingWhoCanInviteAudio = s.whoCanInviteAudio;
    _settingWhoCanChat = s.whoCanChat;
    _settingBattleDuration = s.battleDuration;
    _configuredBattleDurationSec = s.battleDuration.round() * 60;
    if (widget.isHost) {
      _muted = s.muted;
      _cameraOn = s.cameraOn;
      _isMirrored = s.isMirrored;
      _isFrontCamera = s.isFrontCamera;
    }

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
                          ref
                              .read(liveHostSettingsProvider.notifier)
                              .updateWhoCanSpeak(val);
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
                          ref
                              .read(liveHostSettingsProvider.notifier)
                              .updateWhoCanInviteParty(val);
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
                          ref
                              .read(liveHostSettingsProvider.notifier)
                              .updateWhoCanInviteAudio(val);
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
                          ref
                              .read(liveHostSettingsProvider.notifier)
                              .updateWhoCanChat(val);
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
                            _configuredBattleDurationSec = val.round() * 60;
                          });
                          ref
                              .read(liveHostSettingsProvider.notifier)
                              .updateBattleDuration(val);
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
                                _openGifts();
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
                color: selected
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.85),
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
                    padding: const EdgeInsets.symmetric(
                      vertical: 4,
                      horizontal: 4,
                    ),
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

  void _openHostInvitePanel() {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (ctx) => HostInvitePanel(
        repo: ref.read(liveRepositoryProvider),
        roomId: _room.id,
        alreadyOnStage: {_room.hostId, ..._room.coHostIds},
        onInvited: _onHostInvitedUser,
        onClose: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  void _showHostStickersModal() {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (ctx) => Container(
        padding: const EdgeInsets.only(top: 12, bottom: 24),
        decoration: const BoxDecoration(
          color: Color(0xFF0F0E17),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              // Centered Title "Stickers"
              const Text(
                'Stickers',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Roboto',
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 24),
              // Horizontal row with the 3 sticker items
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildHostStickerItem(
                    label: 'Gift',
                    assetPath: 'assets/images/live/sticker_gift.png',
                    iconWidth: 36,
                    iconHeight: 36,
                    onTap: () {
                      Navigator.pop(ctx);
                      setState(() => _giftPickerOpen = true);
                    },
                  ),
                  _buildHostStickerItem(
                    label: 'Goal',
                    assetPath: 'assets/images/live/sticker_goal.png',
                    iconWidth: 28,
                    iconHeight: 32,
                    onTap: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Goal sticker applied'),
                          duration: Duration(seconds: 2),
                          backgroundColor: Color(0xFF1E1C2B),
                        ),
                      );
                    },
                  ),
                  _buildHostStickerItem(
                    label: 'Lucky Wheel',
                    assetPath: 'assets/images/live/sticker_lucky_wheel.png',
                    iconWidth: 32,
                    iconHeight: 32,
                    onTap: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Lucky Wheel sticker applied'),
                          duration: Duration(seconds: 2),
                          backgroundColor: Color(0xFF1E1C2B),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHostStickerItem({
    required String label,
    required String assetPath,
    required double iconWidth,
    required double iconHeight,
    required VoidCallback onTap,
  }) {
    return TapBounce(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: const Color(0x2E000000),
              borderRadius: BorderRadius.circular(20),
            ),
            alignment: Alignment.center,
            child: Image.asset(
              assetPath,
              width: iconWidth,
              height: iconHeight,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              fontFamily: 'Roboto',
              letterSpacing: -0.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _overlay() {
    if (widget.isHost) {
      return _buildHostOverlay();
    }
    return _buildViewerOverlay();
  }

  Widget _buildHostOverlay() {
    return Column(
      children: [
        AnimatedOpacity(
          opacity: _cleanMode ? 0.0 : 1.0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          child: IgnorePointer(ignoring: _cleanMode, child: _buildHostTopBar()),
        ),
        if (_isBattleActive)
          AnimatedOpacity(
            opacity: _cleanMode ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            child: IgnorePointer(
              ignoring: _cleanMode,
              child: Padding(
                padding: const EdgeInsets.only(top: 18),
                child: _buildTopBattleBar(),
              ),
            ),
          ),
        if (_race != null && (_race!.isActive || _race!.isEnded))
          AnimatedOpacity(
            opacity: _cleanMode ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            child: IgnorePointer(
              ignoring: _cleanMode,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                child: Row(
                  children: [
                    CoinRaceBoard(
                      race: _race!,
                      myUserId: _authId,
                      onStage: _canPublish,
                      joining: _joiningRace,
                      avatarUrl: (id) =>
                          ref.read(liveRepositoryProvider).avatarUrl(id),
                      hostAvatarFileId: _room.hostAvatarFileId,
                      hostId: _room.hostId,
                      onJoin: _joinRace,
                      onStartNew: _canPublish ? _startBattleInstantly : null,
                      onGiftRacer: (r) => _openGifts(racerId: r.userId),
                      onOpenProfile: (r) {
                        if (r.userId.isEmpty) return;
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ProfileViewScreen(
                              authId: r.userId,
                              displayName: r.displayName,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (_pendingAsks.isNotEmpty)
          AnimatedOpacity(
            opacity: _cleanMode ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            child: IgnorePointer(
              ignoring: _cleanMode,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: Column(
                  children: [
                    for (final ask in _pendingAsks.take(3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: const Color(0xCC1C1A2A),
                          borderRadius: BorderRadius.circular(16),
                          child: ListTile(
                            dense: true,
                            title: Text(
                              '${ask.name} wants to join the stage',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: () => unawaited(_declineAsk(ask)),
                                  child: const Text('Decline'),
                                ),
                                FilledButton(
                                  onPressed: () => unawaited(_acceptAsk(ask)),
                                  child: const Text('Accept'),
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
        Expanded(
          child: Align(
            alignment: Alignment.bottomLeft,
            child: FractionallySizedBox(
              heightFactor: 0.46,
              alignment: Alignment.bottomLeft,
              widthFactor: 0.72,
              child: AnimatedOpacity(
                opacity: _cleanMode ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                child: IgnorePointer(
                  ignoring: _cleanMode,
                  child: RepaintBoundary(
                    child: ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(14, 0, 8, 4),
                      reverse: true,
                      itemCount: _comments.length,
                      itemBuilder: (_, i) {
                      final c = _comments[_comments.length - 1 - i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _openCommenterProfile(c),
                              child: _buildCommentAvatar(c, size: 18),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    c.from,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.70),
                                      fontWeight: FontWeight.w400,
                                      fontSize: 13,
                                      height: 1.15,
                                      shadows: const [
                                        Shadow(
                                          color: Colors.black54,
                                          blurRadius: 4,
                                          offset: Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    c.isSafety
                                        ? c.text.replaceFirst(
                                            '[AmoraLiv Safety] ',
                                            '',
                                          )
                                        : c.text,
                                    style: TextStyle(
                                      color: c.isSafety
                                          ? const Color(0xFFFBBF24)
                                          : Colors.white,
                                      fontSize: 13,
                                      height: 1.15,
                                      fontWeight: FontWeight.w400,
                                      shadows: const [
                                        Shadow(
                                          color: Colors.black54,
                                          blurRadius: 4,
                                          offset: Offset(0, 1),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (c.pending && !c.isSafety)
                                    const Padding(
                                      padding: EdgeInsets.only(top: 2),
                                      child: AiFilteringLabel(onDark: true),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        _buildHostBottomBar(),
      ],
    );
  }

  Widget _buildHostTopBar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 200) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  TapBounce(
                    onTap: () => _openGiftersAndViewers(initialTab: 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Iconsax.eye, size: 15, color: Colors.white),
                        const SizedBox(width: 5),
                        Text(
                          '$_viewers',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            fontFamily: 'Roboto',
                            shadows: [
                              Shadow(
                                color: Colors.black54,
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  TapBounce(
                    onTap: () => _openGiftersAndViewers(initialTab: 1),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('💎', style: TextStyle(fontSize: 12)),
                        const SizedBox(width: 4),
                        Text(
                          '$_diamondCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            fontFamily: 'Roboto',
                            shadows: [
                              Shadow(
                                color: Colors.black54,
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 16,
                          color: Colors.white70,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7.5,
                          height: 7.5,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFF2D55),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  TapBounce(
                    onTap: _toggleMute,
                    child: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      child: Icon(
                        _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TapBounce(
                    onTap: _enterHostPip,
                    child: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      child: const PipWindowIcon(
                        size: 18.0,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TapBounce(
                    onTap: () => _endLiveAndShowEndedScreen(),
                    child: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHostBottomBar() {
    return AnimatedCrossFade(
      crossFadeState: _cleanMode
          ? CrossFadeState.showSecond
          : CrossFadeState.showFirst,
      duration: const Duration(milliseconds: 250),
      firstChild: Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          0,
          12,
          12 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: (_isCommenting || _commentFocus.hasFocus)
            ? Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xE614121F),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                          width: 1.0,
                        ),
                      ),
                      child: TextField(
                        controller: _commentCtrl,
                        focusNode: _commentFocus,
                        autofocus: true,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) {
                          unawaited(_sendComment());
                        },
                        keyboardType: TextInputType.text,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Say something in live...',
                          hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 14,
                          ),
                          filled: false,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TapBounce(
                    onTap: _sendComment,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.brandPrimary,
                            AppColors.brandSecondary,
                            AppColors.brandAccent,
                          ],
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Iconsax.send_2,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  TapBounce(
                    onTap: _closeCommentInput,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Color(0x2E000000),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 12),
                    child: TapBounce(
                      onTap: _openCommentInput,
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(19),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              LucideIcons.messageSquare,
                              size: 15,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Say something...',
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 13,
                                fontFamily: 'Roboto',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildHostActionButton(
                        icon: LucideIcons.userPlus,
                        label: 'Invite',
                        onTap: _openHostInvitePanel,
                      ),
                      _buildHostActionButton(
                        icon: LucideIcons.smile,
                        label: 'Stickers',
                        onTap: _showHostStickersModal,
                      ),
                      _buildHostActionButton(
                        icon: LucideIcons.swords,
                        label: 'Battle',
                        onTap: _startBattleInstantly,
                      ),
                      _buildHostActionButton(
                        icon: LucideIcons.share2,
                        label: 'Share',
                        onTap: _shareLiveRoom,
                      ),
                      _buildHostActionButton(
                        icon: LucideIcons.messageSquare,
                        label: 'Chats',
                        onTap: _onHostChatTap,
                      ),
                      _buildHostActionButton(
                        icon: LucideIcons.ellipsis,
                        label: 'More',
                        onTap: _showHostMoreModal,
                      ),
                    ],
                  ),
                ],
              ),
      ),
      secondChild: SizedBox(height: 12 + MediaQuery.paddingOf(context).bottom),
    );
  }

  Widget _buildHostActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: TapBounce(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24, color: Colors.white),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w500,
                fontFamily: 'Roboto',
                height: 1.1,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildViewerOverlay() {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 200) {
          return const SizedBox.shrink();
        }
        return Column(
          children: [
            AnimatedOpacity(
              opacity: _cleanMode ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              child: IgnorePointer(
                ignoring: _cleanMode,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TapBounce(
                            onTap: () => _handleBack(),
                            child: Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                          if (_room.isPremium) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4.5,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFA22CC),
                                    Color(0xFF936CE0),
                                    Color(0xFF34ACEA),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFFFA22CC,
                                    ).withValues(alpha: 0.4),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.workspace_premium_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 160,
                                    ),
                                    child: Text(
                                      _room.entryGift != null
                                          ? 'Premium • ${_room.entryGift!.name} (${_room.entryGift!.coinCost} 🪙)'
                                          : 'Premium',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11.5,
                                        letterSpacing: 0.4,
                                        fontFamily: 'Roboto',
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                      const Spacer(),
                      TapBounce(
                        onTap: _openGiftersAndViewers,
                        child: Container(
                          height: 40,
                          constraints: const BoxConstraints(minWidth: 48),
                          color: Colors.transparent,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const Icon(
                                Iconsax.eye,
                                size: 16,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _viewers.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 14,
                                  height: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TapBounce(
                        onTap: _shareLiveRoom,
                        child: Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          child: Transform.flip(
                            flipX: true,
                            child: const Icon(
                              Icons.reply_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedOpacity(
              opacity: _cleanMode ? 0.0 : 1.0,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              child: IgnorePointer(
                ignoring: _cleanMode,
                child: Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: _buildTopBattleBar(),
                ),
              ),
            ),
            if (_race != null && (_race!.isActive || _race!.isEnded))
              AnimatedOpacity(
                opacity: _cleanMode ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                child: IgnorePointer(
                  ignoring: _cleanMode,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                    child: Row(
                      children: [
                        CoinRaceBoard(
                          race: _race!,
                          myUserId: _authId,
                          onStage: _canPublish,
                          joining: _joiningRace,
                          avatarUrl: (id) =>
                              ref.read(liveRepositoryProvider).avatarUrl(id),
                          hostAvatarFileId: _room.hostAvatarFileId,
                          hostId: _room.hostId,
                          onJoin: _joinRace,
                          onStartNew: _canPublish
                              ? _startBattleInstantly
                              : null,
                          onGiftRacer: (r) => _openGifts(racerId: r.userId),
                          onOpenProfile: (r) {
                            if (r.userId.isEmpty) return;
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ProfileViewScreen(
                                  authId: r.userId,
                                  displayName: r.displayName,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (_pendingAsks.isNotEmpty)
              AnimatedOpacity(
                opacity: _cleanMode ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                child: IgnorePointer(
                  ignoring: _cleanMode,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Column(
                      children: [
                        for (final ask in _pendingAsks.take(3))
                          Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Material(
                              color: Color(0xCC1C1A2A),
                              borderRadius: BorderRadius.circular(16),
                              child: ListTile(
                                dense: true,
                                title: Text(
                                  '${ask.name} wants to join the stage',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TextButton(
                                      onPressed: () =>
                                          unawaited(_declineAsk(ask)),
                                      child: Text('Decline'),
                                    ),
                                    FilledButton(
                                      onPressed: () =>
                                          unawaited(_acceptAsk(ask)),
                                      child: Text('Accept'),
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
            if (_invitedByHost && !widget.isHost && !_onStage)
              AnimatedOpacity(
                opacity: _cleanMode ? 0.0 : 1.0,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                child: IgnorePointer(
                  ignoring: _cleanMode,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Material(
                      color: Color(0xCC1C1A2A),
                      borderRadius: BorderRadius.circular(16),
                      child: ListTile(
                        dense: true,
                        title: Text(
                          'The host invited you onto the stage',
                          style: TextStyle(color: Colors.white, fontSize: 13.5),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton(
                              onPressed: _declineHostInvite,
                              child: Text('No'),
                            ),
                            FilledButton(
                              onPressed:
                                  _joiningStage ? null : _acceptHostInvite,
                              child: Text('Join'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: Align(
                alignment: Alignment.bottomLeft,
                child: FractionallySizedBox(
                  heightFactor: 0.46,
                  alignment: Alignment.bottomLeft,
                  widthFactor: 0.72,
                  child: AnimatedOpacity(
                    opacity: _cleanMode ? 0.0 : 1.0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    child: IgnorePointer(
                      ignoring: _cleanMode,
                      child: RepaintBoundary(
                        child: ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(14, 0, 8, 4),
                          reverse: true,
                          itemCount: _comments.length,
                          itemBuilder: (_, i) {
                            final c = _comments[_comments.length - 1 - i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _openCommenterProfile(c),
                                    child: _buildCommentAvatar(c, size: 18),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          c.from,
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.70,
                                            ),
                                            fontWeight: FontWeight.w400,
                                            fontSize: 13,
                                            height: 1.15,
                                            shadows: const [
                                              Shadow(
                                                color: Colors.black54,
                                                blurRadius: 4,
                                                offset: Offset(0, 1),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          c.isSafety
                                              ? c.text.replaceFirst(
                                                  '[AmoraLiv Safety] ',
                                                  '',
                                                )
                                              : c.text,
                                          style: TextStyle(
                                            color: c.isSafety
                                                ? const Color(0xFFFBBF24)
                                                : Colors.white,
                                            fontSize: 13,
                                            height: 1.15,
                                            fontWeight: FontWeight.w400,
                                            shadows: const [
                                              Shadow(
                                                color: Colors.black54,
                                                blurRadius: 4,
                                                offset: Offset(0, 1),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (c.pending && !c.isSafety)
                                          const Padding(
                                            padding: EdgeInsets.only(top: 2),
                                            child: AiFilteringLabel(
                                              onDark: true,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Builder(
              builder: (ctx) {
                final giftWidth = (MediaQuery.sizeOf(ctx).width - 16) / 5;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      _buildQuickGift(
                        'Star',
                        'Free x1',
                        0,
                        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Star/3D/star_3d.png',
                        null,
                        width: giftWidth,
                      ),
                      _buildQuickGift(
                        'Heart',
                        '8',
                        8,
                        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Heart%20suit/3D/heart_suit_3d.png',
                        null,
                        width: giftWidth,
                      ),
                      _buildQuickGift(
                        'Ice Cream',
                        '39',
                        39,
                        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Ice%20cream/3D/ice_cream_3d.png',
                        null,
                        width: giftWidth,
                      ),
                      _buildQuickGift(
                        'Strawberry',
                        '59',
                        59,
                        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Strawberry/3D/strawberry_3d.png',
                        null,
                        width: giftWidth,
                      ),
                      _buildQuickGift(
                        'Party',
                        '79',
                        79,
                        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Party%20popper/3D/party_popper_3d.png',
                        null,
                        width: giftWidth,
                      ),
                      _buildQuickGift(
                        'Rose',
                        '99',
                        99,
                        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Rose/3D/rose_3d.png',
                        null,
                        width: giftWidth,
                      ),
                      _buildQuickGift(
                        'Trophy',
                        '199',
                        199,
                        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Trophy/3D/trophy_3d.png',
                        null,
                        width: giftWidth,
                      ),
                      _buildQuickGift(
                        'Crown',
                        '499',
                        499,
                        'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Crown/3D/crown_3d.png',
                        null,
                        width: giftWidth,
                      ),
                    ],
                  ),
                );
              },
            ),
            AnimatedCrossFade(
              crossFadeState: _cleanMode
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 250),
              firstChild: Padding(
                padding: EdgeInsets.fromLTRB(
                  12,
                  0,
                  12,
                  12 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: (_isCommenting || _commentFocus.hasFocus)
                    ? Row(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xE614121F),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.28),
                                  width: 1.0,
                                ),
                              ),
                              child: TextField(
                                controller: _commentCtrl,
                                focusNode: _commentFocus,
                                autofocus: true,
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) {
                                  unawaited(_sendComment());
                                },
                                keyboardType: TextInputType.text,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Say something in live...',
                                  hintStyle: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.55),
                                    fontSize: 14,
                                  ),
                                  filled: false,
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TapBounce(
                            onTap: _sendComment,
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.brandPrimary,
                                    AppColors.brandSecondary,
                                    AppColors.brandAccent,
                                  ],
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Iconsax.send_2,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          TapBounce(
                            onTap: _closeCommentInput,
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                color: Color(0x2E000000),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                TapBounce(
                                  onTap: _openCommentInput,
                                  child: Container(
                                    width: 48,
                                    height: 48,
                                    color: Colors.transparent,
                                    child: const Center(
                                      child: LiveCommentIcon(
                                        color: Colors.white,
                                        size: 30,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(26),
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                        sigmaX: 12,
                                        sigmaY: 12,
                                      ),
                                      child: Container(
                                        height: 50,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.08,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            26,
                                          ),
                                          border: Border.all(
                                            color: Colors.white.withValues(
                                              alpha: 0.28,
                                            ),
                                            width: 1.0,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(
                                                alpha: 0.15,
                                              ),
                                              blurRadius: 8,
                                              spreadRadius: 0,
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: GestureDetector(
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                onTap: _openHostProfile,
                                                child: Row(
                                                  children: [
                                                    _buildCreatorBadgeAvatar(
                                                      size: 40,
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Column(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .center,
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            _room.hostName,
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style:
                                                                const TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .bold,
                                                                  fontSize:
                                                                      13.5,
                                                                ),
                                                          ),
                                                          Row(
                                                            children: [
                                                              const Text(
                                                                '💎',
                                                                style:
                                                                    TextStyle(
                                                                      fontSize:
                                                                          11,
                                                                    ),
                                                              ),
                                                              const SizedBox(
                                                                width: 3,
                                                              ),
                                                              Text(
                                                                '$_diamondCount',
                                                                style: const TextStyle(
                                                                  color: Colors
                                                                      .white70,
                                                                  fontSize: 11,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            if (!widget.isHost)
                                              Consumer(
                                                builder: (context, ref, _) {
                                                  final hostKey =
                                                      _room.hostId.isNotEmpty
                                                      ? _room.hostId
                                                      : (_room.id.isNotEmpty
                                                            ? _room.id
                                                            : 'host');
                                                  final isFollowingHost =
                                                      ref.watch(
                                                        followingMapProvider,
                                                      )[hostKey] ??
                                                      _following;
                                                  return TapBounce(
                                                    onTap: isFollowingHost
                                                        ? _openBecomeAFan
                                                        : _toggleFollowHost,
                                                    child: Container(
                                                      width: 40,
                                                      height: 40,
                                                      decoration: BoxDecoration(
                                                        gradient:
                                                            const LinearGradient(
                                                              colors: [
                                                                Color(
                                                                  0xFFFA22CC,
                                                                ),
                                                                Color(
                                                                  0xFF936CE0,
                                                                ),
                                                                Color(
                                                                  0xFF34ACEA,
                                                                ),
                                                              ],
                                                              begin: Alignment
                                                                  .topLeft,
                                                              end: Alignment
                                                                  .bottomRight,
                                                            ),
                                                        shape: BoxShape.circle,
                                                        boxShadow: [
                                                          BoxShadow(
                                                            color:
                                                                (isFollowingHost
                                                                        ? const Color(
                                                                            0xFF936CE0,
                                                                          )
                                                                        : AppColors
                                                                              .brandPrimary)
                                                                    .withValues(
                                                                      alpha:
                                                                          0.45,
                                                                    ),
                                                            blurRadius: 6,
                                                            offset:
                                                                const Offset(
                                                                  0,
                                                                  2,
                                                                ),
                                                          ),
                                                        ],
                                                      ),
                                                      alignment:
                                                          Alignment.center,
                                                      child: Icon(
                                                        isFollowingHost
                                                            ? Icons
                                                                  .favorite_rounded
                                                            : Icons.add_rounded,
                                                        color: Colors.white,
                                                        size: 26,
                                                      ),
                                                    ),
                                                  );
                                                },
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (_canPublish) ...[
                                  const SizedBox(width: 8),
                                  TapBounce(
                                    onTap: _toggleMute,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(25),
                                      child: BackdropFilter(
                                        filter: ImageFilter.blur(
                                          sigmaX: 12,
                                          sigmaY: 12,
                                        ),
                                        child: Container(
                                          width: 50,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.08,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            _muted
                                                ? Iconsax.microphone_slash
                                                : Iconsax.microphone,
                                            color: Colors.white,
                                            size: 24,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TapBounce(
                                    onTap: _toggleCamera,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(25),
                                      child: BackdropFilter(
                                        filter: ImageFilter.blur(
                                          sigmaX: 12,
                                          sigmaY: 12,
                                        ),
                                        child: Container(
                                          width: 50,
                                          height: 50,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withValues(
                                              alpha: 0.08,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            _cameraOn
                                                ? Iconsax.video
                                                : Iconsax.video_slash_copy,
                                            color: Colors.white,
                                            size: 24,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          TapBounce(
                            onTap: () => _openGifts(),
                            child: Container(
                              width: 48,
                              height: 48,
                              color: Colors.transparent,
                              child: const Center(
                                child: Icon(
                                  CupertinoIcons.gift_fill,
                                  color: Colors.white,
                                  size: 30,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              secondChild: SizedBox(
                height: 12 + MediaQuery.paddingOf(context).bottom,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildQuickGift(
    String name,
    String price,
    int coinCost,
    String emoji,
    Color? color, {
    double? width,
  }) {
    final itemChild = TapBounce(
      onTap: () {
        final matchedGift = _gifts.firstWhere(
          (g) => g.name.toLowerCase() == name.toLowerCase() || g.emoji == emoji,
          orElse: () => LiveGift(
            id: 'q_${name.toLowerCase().replaceAll(' ', '_')}',
            name: name,
            emoji: emoji,
            coinCost: coinCost,
            color: '#FF2D55',
          ),
        );
        _sendGift(matchedGift);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.network(
            emoji,
            width: 36,
            height: 36,
            fit: BoxFit.contain,
            errorBuilder: (c, e, s) => const Icon(
              CupertinoIcons.gift_fill,
              size: 28,
              color: Colors.amber,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (coinCost > 0) ...[
                const AmoraCoinIcon(size: 11),
                const SizedBox(width: 3),
              ],
              Text(
                price,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (width != null) {
      return SizedBox(width: width, child: itemChild);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: itemChild,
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
    final idx =
        seed.codeUnits.fold(0, (a, b) => a + b).abs() %
        _realProfileImages.length;
    return _realProfileImages[idx];
  }

  Future<void> _fetchHostProfileIfNeeded() async {
    final hostKey = _room.hostId.trim();
    if (hostKey.isEmpty || hostKey == 'host') return;
    try {
      if (sl.isRegistered<ProfileRepository>()) {
        final doc = await sl<ProfileRepository>().profileFor(hostKey);
        if (doc != null && mounted) {
          final fileId = (doc.data['avatarFileId'] as String?)?.trim() ?? '';
          if (fileId.isNotEmpty && fileId != _creatorAvatar) {
            setState(() {
              _creatorAvatar = fileId;
            });
          }
        }
      }
    } catch (_) {}
  }

  String _resolveCreatorAvatar() {
    final isMyHostRoom =
        widget.isHost || (_authId.isNotEmpty && _room.hostId == _authId);
    if (isMyHostRoom) {
      final initialMe = sl.isRegistered<ProfileRepository>()
          ? sl<ProfileRepository>().peekMine()
          : null;
      final myFile = (initialMe?.data['avatarFileId'] as String?)?.trim();
      if (myFile != null && myFile.isNotEmpty) {
        return myFile == 'koala'
            ? 'assets/images/koala_profile_cover.jpg'
            : myFile;
      }
      if (_myAvatar != null &&
          _myAvatar!.isNotEmpty &&
          !_realProfileImages.contains(_myAvatar)) {
        return _myAvatar == 'koala'
            ? 'assets/images/koala_profile_cover.jpg'
            : _myAvatar!;
      }
      final hostAvatar = _room.hostAvatarFileId.trim();
      if (hostAvatar.isNotEmpty && !_realProfileImages.contains(hostAvatar)) {
        return hostAvatar == 'koala'
            ? 'assets/images/koala_profile_cover.jpg'
            : hostAvatar;
      }
      return 'assets/images/koala_profile_cover.jpg';
    }

    if (_creatorAvatar != null && _creatorAvatar!.isNotEmpty) {
      return _creatorAvatar!;
    }

    final hostAvatar = _room.hostAvatarFileId.trim();
    if (hostAvatar.isNotEmpty) {
      return hostAvatar;
    }

    final rawAsset = _room.avatarAsset?.trim() ?? '';
    if (rawAsset.isNotEmpty &&
        !rawAsset.contains('avatar_diana') &&
        !rawAsset.contains('avatar_paul')) {
      return rawAsset;
    }

    final rawFallback = _room.assetFallback?.trim() ?? '';
    if (rawFallback.isNotEmpty && !rawFallback.contains('explore_lake')) {
      return rawFallback;
    }

    if (rawAsset.isNotEmpty) return rawAsset;
    if (rawFallback.isNotEmpty) return rawFallback;

    return _realProfileImageFor(
      _room.hostName.isNotEmpty ? _room.hostName : 'creator',
    );
  }

  Widget _buildCreatorBadgeAvatar({double size = 40}) {
    final avatar = _resolveCreatorAvatar().trim();
    final isMyHostRoom =
        widget.isHost || (_authId.isNotEmpty && _room.hostId == _authId);
    final fallbackAsset = isMyHostRoom
        ? 'assets/images/koala_profile_cover.jpg'
        : _realProfileImageFor(
            _room.hostName.isNotEmpty ? _room.hostName : 'creator',
          );

    Widget imageWidget;
    if (avatar.startsWith('http://') || avatar.startsWith('https://')) {
      imageWidget = CachedNetworkImage(
        imageUrl: avatar,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: (_, _) => Container(color: const Color(0xFF2C2C2E)),
        errorWidget: (_, _, _) => Image.asset(
          fallbackAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    } else if (avatar.startsWith('assets/')) {
      imageWidget = Image.asset(
        avatar,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Image.asset(
          fallbackAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
        ),
      );
    } else if (avatar.startsWith('/') ||
        avatar.contains(r':\') ||
        File(avatar).existsSync()) {
      final f = File(avatar);
      if (f.existsSync()) {
        imageWidget = Image.file(
          f,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Image.asset(
            fallbackAsset,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        );
      } else {
        imageWidget = Image.asset(
          fallbackAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
        );
      }
    } else if (avatar.isNotEmpty) {
      final url = ref.read(socialRepositoryProvider).avatarUrl(avatar);
      if (url.isNotEmpty) {
        imageWidget = CachedNetworkImage(
          imageUrl: url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, _) => Container(color: const Color(0xFF2C2C2E)),
          errorWidget: (_, _, _) => Image.asset(
            fallbackAsset,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        );
      } else {
        imageWidget = Image.asset(
          fallbackAsset,
          width: size,
          height: size,
          fit: BoxFit.cover,
        );
      }
    } else {
      imageWidget = Image.asset(
        fallbackAsset,
        width: size,
        height: size,
        fit: BoxFit.cover,
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: ClipOval(child: imageWidget),
    );
  }

  Widget _commentRealProfileAvatar(String seed, double size) {
    final assetPath = _realProfileImageFor(seed);
    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        width: size,
        height: size,
        color: const Color(0xFF2A2836),
        child: const Icon(Icons.person, color: Colors.white70, size: 16),
      ),
    );
  }

  Widget _buildCommentAvatar(_Comment c, {double size = 20}) {
    if (c.isSafety) {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: Color(0x33FBBF24),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.shield_rounded,
          size: size * 0.55,
          color: const Color(0xFFFBBF24),
        ),
      );
    }

    final raw = c.avatar?.trim() ?? '';
    Widget? imageWidget;

    if (raw.isNotEmpty) {
      if (raw.startsWith('assets/')) {
        imageWidget = Image.asset(
          raw,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _commentRealProfileAvatar(c.from, size),
        );
      } else if (raw.startsWith('http://') || raw.startsWith('https://')) {
        imageWidget = CachedNetworkImage(
          imageUrl: raw,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorWidget: (_, _, _) => _commentRealProfileAvatar(c.from, size),
        );
      } else if (raw.startsWith('/') ||
          raw.contains(r':\') ||
          File(raw).existsSync()) {
        final f = File(raw);
        if (f.existsSync()) {
          imageWidget = Image.file(
            f,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _commentRealProfileAvatar(c.from, size),
          );
        }
      } else {
        final url = ref.read(liveRepositoryProvider).avatarUrl(raw);
        if (url.isNotEmpty) {
          imageWidget = CachedNetworkImage(
            imageUrl: url,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorWidget: (_, _, _) => _commentRealProfileAvatar(c.from, size),
          );
        }
      }
    }

    imageWidget ??= _commentRealProfileAvatar(c.from, size);

    return Container(
      width: size,
      height: size,
      margin: const EdgeInsets.only(top: 1),
      child: ClipOval(child: imageWidget),
    );
  }

  Widget _giftOverlay() {
    final burst = _burst!;
    return IgnorePointer(
      child: FadeTransition(
        opacity: Tween<double>(begin: 1.0, end: 0.0).animate(
          CurvedAnimation(
            parent: _burstAnim,
            curve: const Interval(0.65, 1.0, curve: Curves.easeOut),
          ),
        ),
        child: Center(
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.5, end: 1.2).animate(
              CurvedAnimation(
                parent: _burstAnim,
                curve: const Interval(0.0, 0.45, curve: Curves.easeOutBack),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (burst.emoji.startsWith('assets/'))
                  Image.asset(
                    burst.emoji,
                    width: 140,
                    height: 140,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(
                      CupertinoIcons.gift_fill,
                      color: Colors.amber,
                      size: 90,
                    ),
                  )
                else if (burst.emoji.startsWith('http'))
                  CachedNetworkImage(
                    imageUrl: burst.emoji,
                    width: 140,
                    height: 140,
                    fit: BoxFit.contain,
                    errorWidget: (_, _, _) => const Icon(
                      CupertinoIcons.gift_fill,
                      color: Colors.amber,
                      size: 90,
                    ),
                  )
                else
                  const Icon(
                    CupertinoIcons.gift_fill,
                    color: Colors.amber,
                    size: 90,
                  ),
                const SizedBox(height: 12),
                Text(
                  '${burst.from} sent ${burst.name}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    shadows: [
                      Shadow(
                        color: Colors.black87,
                        blurRadius: 12,
                        offset: Offset(0, 2),
                      ),
                      Shadow(
                        color: Colors.black54,
                        blurRadius: 24,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ZegoCanvas extends StatefulWidget {
  final ValueChanged<int> onViewCreated;
  const _ZegoCanvas({super.key, required this.onViewCreated});

  @override
  State<_ZegoCanvas> createState() => _ZegoCanvasState();
}

class _ZegoCanvasState extends State<_ZegoCanvas> {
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
      try {
        ZegoExpressEngine.instance.destroyCanvasView(_viewId!);
      } catch (_) {}
      _viewId = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _child ?? ColoredBox(color: Color(0xFF0B0A14));
}

class _FloatingHeart {
  final Key key;
  final double x;
  final Color color;
  _FloatingHeart(this.key, this.x, this.color);
}

class _TapHeart {
  final Key key;
  final Offset position;
  final double angle;
  final Color color;

  _TapHeart({
    required this.key,
    required this.position,
    required this.angle,
    required this.color,
  });
}

class _TapHeartWidget extends StatefulWidget {
  final _TapHeart heart;
  final VoidCallback onEnd;

  const _TapHeartWidget({
    required Key key,
    required this.heart,
    required this.onEnd,
  }) : super(key: key);

  @override
  State<_TapHeartWidget> createState() => _TapHeartWidgetState();
}

class _TapHeartWidgetState extends State<_TapHeartWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _opacityAnim;
  late final Animation<double> _yAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _scaleAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 0.1,
          end: 1.25,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.25,
          end: 1.0,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 0.75,
        ).chain(CurveTween(curve: Curves.easeIn)),
        weight: 40,
      ),
    ]).animate(_ctrl);

    _yAnim = Tween<double>(
      begin: 0,
      end: -65,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));

    _opacityAnim = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween<double>(1.0), weight: 55),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1.0,
          end: 0.0,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
    ]).animate(_ctrl);

    _ctrl.forward().then((_) {
      if (mounted) widget.onEnd();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double heartSize = 84;
    return Positioned(
      left: widget.heart.position.dx - (heartSize / 2),
      top: widget.heart.position.dy - (heartSize / 2),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) {
          return Opacity(
            opacity: _opacityAnim.value.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, _yAnim.value),
              child: Transform.rotate(
                angle: widget.heart.angle,
                child: Transform.scale(
                  scale: _scaleAnim.value,
                  child: Icon(
                    Icons.favorite_rounded,
                    size: heartSize,
                    color: widget.heart.color,
                    shadows: [
                      Shadow(
                        color: widget.heart.color.withValues(alpha: 0.75),
                        blurRadius: 20,
                      ),
                      const Shadow(
                        color: Colors.black45,
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FloatingHeartItem extends StatefulWidget {
  final _FloatingHeart heart;
  final VoidCallback onEnd;

  _FloatingHeartItem({required this.heart, required this.onEnd})
    : super(key: heart.key);

  @override
  State<_FloatingHeartItem> createState() => _FloatingHeartItemState();
}

class _FloatingHeartItemState extends State<_FloatingHeartItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _yAnim;
  late final Animation<double> _opacityAnim;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 1800),
    );
    _yAnim = Tween<double>(
      begin: 0,
      end: -350,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _opacityAnim = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Interval(0.6, 1.0)));
    _scaleAnim = Tween<double>(
      begin: 0.6,
      end: 1.3,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Interval(0.0, 0.3)));
    _ctrl.forward().then((_) {
      if (mounted) widget.onEnd();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        return Transform.translate(
          offset: Offset(widget.heart.x, _yAnim.value),
          child: Opacity(
            opacity: _opacityAnim.value,
            child: Transform.scale(
              scale: _scaleAnim.value,
              child: Icon(
                Icons.favorite_rounded,
                color: widget.heart.color,
                size: 30,
              ),
            ),
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Demo looping video background (shown when no real Zego stream is available)
// ---------------------------------------------------------------------------
class _DemoVideoBackground extends StatefulWidget {
  final String fallbackAsset;
  const _DemoVideoBackground({required this.fallbackAsset});

  @override
  State<_DemoVideoBackground> createState() => _DemoVideoBackgroundState();
}

class _DemoVideoBackgroundState extends State<_DemoVideoBackground> {
  VideoPlayerController? _ctrl;
  bool _videoReady = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      final ctrl = VideoPlayerController.asset('assets/videos/live_demo.mp4');
      await ctrl.initialize();
      ctrl.setLooping(true);
      ctrl.setVolume(
        0,
      ); // muted ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â demo only
      ctrl.play();
      if (mounted) {
        setState(() {
          _ctrl = ctrl;
          _videoReady = true;
        });
      }
    } catch (e) {
      debugPrint('Demo video init failed: $e');
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_videoReady && _ctrl != null)
          FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
              width: _ctrl!.value.size.width,
              height: _ctrl!.value.size.height,
              child: VideoPlayer(_ctrl!),
            ),
          )
        else
          Image.asset(
            widget.fallbackAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: Color(0xFF0B0A14)),
          ),
        // Cinematic dark vignette
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0x88000000),
                Color(0x00000000),
                Color(0x22000000),
                Color(0xDD000000),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Picture-in-picture floating window icon matching the reference design.
class PipWindowIcon extends StatelessWidget {
  final double size;
  final Color color;

  const PipWindowIcon({super.key, this.size = 18.0, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    final width = size * (38.0 / 32.0);
    return SizedBox(
      width: width,
      height: size,
      child: CustomPaint(painter: _PipWindowIconPainter(color: color)),
    );
  }
}

class _PipWindowIconPainter extends CustomPainter {
  final Color color;

  const _PipWindowIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.height * (3.0 / 32.0);
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Outer rounded rectangle
    final halfStroke = strokeWidth / 2.0;
    final outerRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        halfStroke,
        halfStroke,
        size.width - strokeWidth,
        size.height - strokeWidth,
      ),
      Radius.circular(size.height * (5.0 / 32.0)),
    );
    canvas.drawRRect(outerRRect, strokePaint);

    // Inner filled window in bottom-right corner
    final innerW = size.width * (14.0 / 38.0);
    final innerH = size.height * (10.0 / 32.0);
    final marginR = size.width * (6.5 / 38.0);
    final marginB = size.height * (6.5 / 32.0);
    final innerRadius = size.height * (1.5 / 32.0);

    final innerLeft = size.width - marginR - innerW;
    final innerTop = size.height - marginB - innerH;

    final innerRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(innerLeft, innerTop, innerW, innerH),
      Radius.circular(innerRadius),
    );
    canvas.drawRRect(innerRRect, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _PipWindowIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
