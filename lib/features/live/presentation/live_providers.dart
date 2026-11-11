import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/di/injector.dart';
import '../data/live_repository.dart';

final liveRepositoryProvider =
    Provider<LiveRepository>((_) => sl<LiveRepository>());

/// Synchronized diamond counts across screens (Home screen thumbnail, Live Room creator badge, etc.)
final roomDiamondsMapProvider = StateProvider<Map<String, int>>((ref) => {});

/// State representing live settings (Who can speak, party invite, audio invite, chat, battle duration, hardware toggles)
class LiveHostSettings {
  final String whoCanSpeak;
  final String whoCanInviteParty;
  final String whoCanInviteAudio;
  final String whoCanChat;
  final double battleDuration;
  final bool muted;
  final bool cameraOn;
  final bool isMirrored;
  final bool isFrontCamera;

  const LiveHostSettings({
    this.whoCanSpeak = 'My network',
    this.whoCanInviteParty = 'Everyone',
    this.whoCanInviteAudio = 'Everyone',
    this.whoCanChat = 'Everyone',
    this.battleDuration = 30.0,
    this.muted = false,
    this.cameraOn = true,
    this.isMirrored = false,
    this.isFrontCamera = true,
  });

  LiveHostSettings copyWith({
    String? whoCanSpeak,
    String? whoCanInviteParty,
    String? whoCanInviteAudio,
    String? whoCanChat,
    double? battleDuration,
    bool? muted,
    bool? cameraOn,
    bool? isMirrored,
    bool? isFrontCamera,
  }) {
    return LiveHostSettings(
      whoCanSpeak: whoCanSpeak ?? this.whoCanSpeak,
      whoCanInviteParty: whoCanInviteParty ?? this.whoCanInviteParty,
      whoCanInviteAudio: whoCanInviteAudio ?? this.whoCanInviteAudio,
      whoCanChat: whoCanChat ?? this.whoCanChat,
      battleDuration: battleDuration ?? this.battleDuration,
      muted: muted ?? this.muted,
      cameraOn: cameraOn ?? this.cameraOn,
      isMirrored: isMirrored ?? this.isMirrored,
      isFrontCamera: isFrontCamera ?? this.isFrontCamera,
    );
  }
}

class LiveHostSettingsNotifier extends StateNotifier<LiveHostSettings> {
  LiveHostSettingsNotifier() : super(const LiveHostSettings()) {
    _load();
  }

  static const _prefix = 'live_host_settings_';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final whoCanSpeak = prefs.getString('${_prefix}who_can_speak');
      final whoCanInviteParty = prefs.getString('${_prefix}who_can_invite_party');
      final whoCanInviteAudio = prefs.getString('${_prefix}who_can_invite_audio');
      final whoCanChat = prefs.getString('${_prefix}who_can_chat');
      final battleDuration = prefs.getDouble('${_prefix}battle_duration');
      final muted = prefs.getBool('${_prefix}muted');
      final cameraOn = prefs.getBool('${_prefix}camera_on');
      final isMirrored = prefs.getBool('${_prefix}is_mirrored');
      final isFrontCamera = prefs.getBool('${_prefix}is_front_camera');

      state = state.copyWith(
        whoCanSpeak: whoCanSpeak,
        whoCanInviteParty: whoCanInviteParty,
        whoCanInviteAudio: whoCanInviteAudio,
        whoCanChat: whoCanChat,
        battleDuration: battleDuration,
        muted: muted,
        cameraOn: cameraOn,
        isMirrored: isMirrored,
        isFrontCamera: isFrontCamera,
      );
    } catch (_) {}
  }

  void updateWhoCanSpeak(String val) {
    state = state.copyWith(whoCanSpeak: val);
    _persistString('${_prefix}who_can_speak', val);
  }

  void updateWhoCanInviteParty(String val) {
    state = state.copyWith(whoCanInviteParty: val);
    _persistString('${_prefix}who_can_invite_party', val);
  }

  void updateWhoCanInviteAudio(String val) {
    state = state.copyWith(whoCanInviteAudio: val);
    _persistString('${_prefix}who_can_invite_audio', val);
  }

  void updateWhoCanChat(String val) {
    state = state.copyWith(whoCanChat: val);
    _persistString('${_prefix}who_can_chat', val);
  }

  void updateBattleDuration(double val) {
    state = state.copyWith(battleDuration: val);
    _persistDouble('${_prefix}battle_duration', val);
  }

  void updateMuted(bool val) {
    state = state.copyWith(muted: val);
    _persistBool('${_prefix}muted', val);
  }

  void updateCameraOn(bool val) {
    state = state.copyWith(cameraOn: val);
    _persistBool('${_prefix}camera_on', val);
  }

  void updateIsMirrored(bool val) {
    state = state.copyWith(isMirrored: val);
    _persistBool('${_prefix}is_mirrored', val);
  }

  void updateIsFrontCamera(bool val) {
    state = state.copyWith(isFrontCamera: val);
    _persistBool('${_prefix}is_front_camera', val);
  }

  void updateAll({
    String? whoCanSpeak,
    String? whoCanInviteParty,
    String? whoCanInviteAudio,
    String? whoCanChat,
    double? battleDuration,
    bool? muted,
    bool? cameraOn,
    bool? isMirrored,
    bool? isFrontCamera,
  }) {
    state = state.copyWith(
      whoCanSpeak: whoCanSpeak,
      whoCanInviteParty: whoCanInviteParty,
      whoCanInviteAudio: whoCanInviteAudio,
      whoCanChat: whoCanChat,
      battleDuration: battleDuration,
      muted: muted,
      cameraOn: cameraOn,
      isMirrored: isMirrored,
      isFrontCamera: isFrontCamera,
    );
    if (whoCanSpeak != null) _persistString('${_prefix}who_can_speak', whoCanSpeak);
    if (whoCanInviteParty != null) _persistString('${_prefix}who_can_invite_party', whoCanInviteParty);
    if (whoCanInviteAudio != null) _persistString('${_prefix}who_can_invite_audio', whoCanInviteAudio);
    if (whoCanChat != null) _persistString('${_prefix}who_can_chat', whoCanChat);
    if (battleDuration != null) _persistDouble('${_prefix}battle_duration', battleDuration);
    if (muted != null) _persistBool('${_prefix}muted', muted);
    if (cameraOn != null) _persistBool('${_prefix}camera_on', cameraOn);
    if (isMirrored != null) _persistBool('${_prefix}is_mirrored', isMirrored);
    if (isFrontCamera != null) _persistBool('${_prefix}is_front_camera', isFrontCamera);
  }

  Future<void> _persistString(String key, String val) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(key, val);
    } catch (_) {}
  }

  Future<void> _persistDouble(String key, double val) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setDouble(key, val);
    } catch (_) {}
  }

  Future<void> _persistBool(String key, bool val) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(key, val);
    } catch (_) {}
  }
}

final liveHostSettingsProvider =
    StateNotifierProvider<LiveHostSettingsNotifier, LiveHostSettings>(
  (ref) => LiveHostSettingsNotifier(),
);
