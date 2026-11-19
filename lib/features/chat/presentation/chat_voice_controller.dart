import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/di/injector.dart';
import '../../../core/env/app_env.dart';

enum VoiceStartResult {
  started,
  permissionDenied,
  permissionRequestedInterrupted,
  unavailable,
  cancelled,
}

enum VoicePlayResult {
  playing,
  stopped,
  noAudioFile,
  unavailable,
  error,
}

/// Manages real microphone recording and speaker audio playback for chat voice notes.
class ChatVoiceController {
  ChatVoiceController({
    this.onPlaybackChanged,
    AudioRecorder? recorder,
    AudioPlayer? player,
    Future<bool> Function()? checkMicPermission,
    Future<bool> Function()? requestMicPermission,
    Future<Directory> Function()? voiceDirectoryProvider,
  })  : _recorder = recorder,
        _player = player,
        _checkMicPermission = checkMicPermission,
        _requestMicPermission = requestMicPermission,
        _voiceDirectoryProvider = voiceDirectoryProvider;

  final VoidCallback? onPlaybackChanged;
  final Future<bool> Function()? _checkMicPermission;
  final Future<bool> Function()? _requestMicPermission;
  final Future<Directory> Function()? _voiceDirectoryProvider;

  AudioRecorder? _recorder;
  AudioPlayer? _player;
  bool _playerInitialized = false;
  bool _disposed = false;

  int _recordSessionId = 0;
  Future<VoiceStartResult>? _activeStartFuture;
  String? _currentRecordingPath;
  bool _recorderStartedForSession = false;
  VoiceStartResult _lastStartResult = VoiceStartResult.cancelled;

  int _playToken = 0;
  String? _playingMessageId;
  int _playingPositionMs = 0;
  int _playingDurationMs = 0;

  final Map<String, String> _localPathCache = {};

  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<void>? _completeSub;

  String? get playingMessageId => _playingMessageId;
  int get playingPositionMs => _playingPositionMs;
  int get playingDurationMs => _playingDurationMs;
  VoiceStartResult get lastStartResult => _lastStartResult;

  void cacheLocalPath(String messageId, String localPath) {
    final normalized = _normalizeLocalPath(localPath);
    if (messageId.isNotEmpty && normalized != null) {
      _localPathCache[messageId] = normalized;
    }
  }

  Future<VoiceStartResult> startRecording() {
    final session = ++_recordSessionId;
    _recorderStartedForSession = false;
    _currentRecordingPath = null;
    _lastStartResult = VoiceStartResult.cancelled;
    final future = _runStartRecording(session);
    _activeStartFuture = future;
    return future;
  }

  Future<VoiceStartResult> _runStartRecording(int session) async {
    try {
      if (_checkMicPermission == null &&
          _recorder == null &&
          Platform.environment.containsKey('FLUTTER_TEST')) {
        _lastStartResult = VoiceStartResult.unavailable;
        return VoiceStartResult.unavailable;
      }

      await stopPlayback();
      if (_disposed || session != _recordSessionId) {
        return VoiceStartResult.cancelled;
      }

      final alreadyGranted = await _hasMicrophonePermission();
      if (_disposed || session != _recordSessionId) {
        return VoiceStartResult.cancelled;
      }

      if (!alreadyGranted) {
        final granted = await _askMicrophonePermission();
        _lastStartResult = granted
            ? VoiceStartResult.permissionRequestedInterrupted
            : VoiceStartResult.permissionDenied;
        return _lastStartResult;
      }

      final voiceDir = await _resolveVoiceDirectory();
      if (_disposed || session != _recordSessionId) {
        return VoiceStartResult.cancelled;
      }

      final filePath =
          '${voiceDir.path}${Platform.pathSeparator}voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      _currentRecordingPath = filePath;

      final recorder = _recorder ??= AudioRecorder();
      await _startWithFallbackConfig(recorder, filePath);

      if (_disposed || session != _recordSessionId) {
        try {
          await recorder.cancel();
        } catch (_) {}
        _deleteFileQuietly(filePath);
        _currentRecordingPath = null;
        return VoiceStartResult.cancelled;
      }

      _recorderStartedForSession = true;
      _lastStartResult = VoiceStartResult.started;
      return VoiceStartResult.started;
    } on MissingPluginException {
      _lastStartResult = VoiceStartResult.unavailable;
      return VoiceStartResult.unavailable;
    } on UnimplementedError {
      _lastStartResult = VoiceStartResult.unavailable;
      return VoiceStartResult.unavailable;
    } catch (e) {
      debugPrint('ChatVoiceController startRecording error: $e');
      if (_currentRecordingPath != null) {
        _deleteFileQuietly(_currentRecordingPath!);
        _currentRecordingPath = null;
      }
      _lastStartResult = (_disposed || session != _recordSessionId)
          ? VoiceStartResult.cancelled
          : VoiceStartResult.unavailable;
      return _lastStartResult;
    }
  }

  Future<void> _startWithFallbackConfig(
    AudioRecorder recorder,
    String filePath,
  ) async {
    // Prefer Android MediaRecorder (useLegacy: true) without Bluetooth SCO setup
    // so short/quick voice holds reliably flush valid .m4a audio headers.
    const primaryConfig = RecordConfig(
      encoder: AudioEncoder.aacLc,
      bitRate: 128000,
      sampleRate: 44100,
      numChannels: 1,
      androidConfig: AndroidRecordConfig(
        useLegacy: true,
        manageBluetooth: false,
        audioSource: AndroidAudioSource.mic,
      ),
    );
    try {
      await recorder.start(primaryConfig, path: filePath);
    } on MissingPluginException {
      rethrow;
    } on UnimplementedError {
      rethrow;
    } catch (_) {
      _deleteFileQuietly(filePath);
      const fallbackConfig = RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
        numChannels: 1,
        androidConfig: AndroidRecordConfig(
          useLegacy: false,
          manageBluetooth: false,
          audioSource: AndroidAudioSource.mic,
        ),
      );
      await recorder.start(fallbackConfig, path: filePath);
    }
  }

  Future<String?> stopRecording() async {
    final pendingStart = _activeStartFuture;
    if (pendingStart != null) {
      try {
        await pendingStart.timeout(const Duration(seconds: 2));
      } catch (_) {}
    }

    final recorder = _recorder;
    final expectedPath = _normalizeLocalPath(_currentRecordingPath);
    final wasStarted = _recorderStartedForSession;
    _recorderStartedForSession = false;
    _currentRecordingPath = null;
    _activeStartFuture = null;

    if (recorder == null || !wasStarted) {
      return null;
    }

    try {
      final stoppedPath = _normalizeLocalPath(await recorder.stop());
      final candidates = <String>[
        ?stoppedPath,
        if (expectedPath != null && expectedPath != stoppedPath) expectedPath,
      ];
      for (final candidate in candidates) {
        final file = File(candidate);
        if (file.existsSync() && file.lengthSync() > 0) {
          return candidate;
        }
      }
      for (final candidate in candidates) {
        _deleteFileQuietly(candidate);
      }
      return null;
    } catch (e) {
      debugPrint('ChatVoiceController stopRecording error: $e');
      if (expectedPath != null) _deleteFileQuietly(expectedPath);
      return null;
    }
  }

  Future<void> cancelRecording() async {
    _recordSessionId++;
    final pendingStart = _activeStartFuture;
    if (pendingStart != null) {
      try {
        await pendingStart.timeout(const Duration(seconds: 1));
      } catch (_) {}
    }
    _activeStartFuture = null;
    _recorderStartedForSession = false;
    final path = _currentRecordingPath;
    _currentRecordingPath = null;

    final recorder = _recorder;
    if (recorder != null) {
      try {
        await recorder.cancel();
      } catch (_) {
        try {
          await recorder.stop();
        } catch (_) {}
      }
    }
    if (path != null) {
      _deleteFileQuietly(path);
    }
  }

  Future<VoicePlayResult> togglePlay({
    required String messageId,
    required String? mediaSource,
    required int fallbackDurationSec,
  }) async {
    if (_disposed) return VoicePlayResult.stopped;

    if (_playingMessageId == messageId) {
      await stopPlayback();
      return VoicePlayResult.stopped;
    }

    await stopPlayback();
    if (_disposed) return VoicePlayResult.stopped;

    final token = ++_playToken;
    final resolvedSource = await _resolvePlaybackSource(
      messageId: messageId,
      mediaSource: mediaSource,
    );
    if (_disposed || token != _playToken) {
      return VoicePlayResult.stopped;
    }
    if (resolvedSource == null) {
      return VoicePlayResult.noAudioFile;
    }

    try {
      final player = await _ensurePlayer();
      if (_disposed || token != _playToken) {
        return VoicePlayResult.stopped;
      }
      _playingMessageId = messageId;
      _playingPositionMs = 0;
      _playingDurationMs = (fallbackDurationSec > 0 ? fallbackDurationSec : 1) * 1000;
      _notifyPlaybackChanged();

      await player.setVolume(1.0);
      if (_disposed || token != _playToken) {
        return VoicePlayResult.stopped;
      }
      await player.play(resolvedSource);
      return VoicePlayResult.playing;
    } on MissingPluginException {
      if (token == _playToken) _clearPlaybackState();
      return VoicePlayResult.unavailable;
    } on UnimplementedError {
      if (token == _playToken) _clearPlaybackState();
      return VoicePlayResult.unavailable;
    } catch (e) {
      debugPrint('ChatVoiceController togglePlay error: $e');
      if (token == _playToken) _clearPlaybackState();
      return VoicePlayResult.error;
    }
  }

  Future<void> stopPlayback() async {
    _playToken++;
    final hadPlaying = _playingMessageId != null;
    _playingMessageId = null;
    _playingPositionMs = 0;
    _playingDurationMs = 0;

    final player = _player;
    if (player != null) {
      try {
        await player.stop();
      } catch (_) {}
    }
    if (hadPlaying) {
      _notifyPlaybackChanged();
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _recordSessionId++;
    _playToken++;

    await _positionSub?.cancel();
    await _durationSub?.cancel();
    await _completeSub?.cancel();

    final player = _player;
    _player = null;
    if (player != null) {
      try {
        await player.stop();
      } catch (_) {}
      try {
        await player.dispose();
      } catch (_) {}
    }

    final recorder = _recorder;
    _recorder = null;
    if (recorder != null) {
      try {
        await recorder.cancel();
      } catch (_) {}
      try {
        await recorder.dispose();
      } catch (_) {}
    }
  }

  Future<AudioPlayer> _ensurePlayer() async {
    final player = _player ??= AudioPlayer();
    if (_playerInitialized) return player;
    _playerInitialized = true;

    try {
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            audioMode: AndroidAudioMode.normal,
            stayAwake: false,
            contentType: AndroidContentType.speech,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {AVAudioSessionOptions.duckOthers},
          ),
        ),
      );
    } catch (_) {}

    _positionSub = player.onPositionChanged.listen((pos) {
      if (_disposed || _playingMessageId == null) return;
      _playingPositionMs = pos.inMilliseconds;
      _notifyPlaybackChanged();
    });

    _durationSub = player.onDurationChanged.listen((dur) {
      if (_disposed || _playingMessageId == null) return;
      if (dur.inMilliseconds > 0) {
        _playingDurationMs = dur.inMilliseconds;
        _notifyPlaybackChanged();
      }
    });

    _completeSub = player.onPlayerComplete.listen((_) {
      if (_disposed) return;
      _clearPlaybackState();
    });

    return player;
  }

  Future<Source?> _resolvePlaybackSource({
    required String messageId,
    required String? mediaSource,
  }) async {
    final cachedPath = _normalizeLocalPath(_localPathCache[messageId]);
    if (cachedPath != null) {
      final cachedFile = File(cachedPath);
      if (cachedFile.existsSync() && cachedFile.lengthSync() > 0) {
        return DeviceFileSource(cachedPath);
      }
    }

    final raw = mediaSource?.trim();
    if (raw == null || raw.isEmpty) return null;

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return UrlSource(raw);
    }

    final localPath = _normalizeLocalPath(raw);
    if (localPath != null) {
      final localFile = File(localPath);
      if (localFile.existsSync() && localFile.lengthSync() > 0) {
        return DeviceFileSource(localPath);
      }
    }

    if (_looksLikeLocalPath(raw)) {
      return null;
    }

    if (sl.isRegistered<AppwriteService>()) {
      final svc = sl<AppwriteService>();
      try {
        final bytes = await svc.storage.getFileView(
          bucketId: AppEnv.chatMediaBucket,
          fileId: raw,
        );
        if (bytes.isNotEmpty) {
          return BytesSource(bytes);
        }
      } catch (_) {}

      final url = svc.fileView(AppEnv.chatMediaBucket, raw);
      if (url.isNotEmpty) {
        return UrlSource(url);
      }
    }

    return null;
  }

  static String? _normalizeLocalPath(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.startsWith('file://')) {
      try {
        final parsed = Uri.parse(trimmed).toFilePath();
        return parsed.isEmpty ? null : parsed;
      } catch (_) {
        return null;
      }
    }
    return trimmed;
  }

  static bool _looksLikeLocalPath(String raw) {
    return raw.startsWith('file://') ||
        raw.startsWith('/') ||
        raw.contains(Platform.pathSeparator) ||
        RegExp(r'^[a-zA-Z]:[\\/]').hasMatch(raw) ||
        raw.endsWith('.m4a') ||
        raw.endsWith('.aac') ||
        raw.endsWith('.wav') ||
        raw.endsWith('.mp3') ||
        raw.endsWith('.ogg');
  }

  Future<bool> _hasMicrophonePermission() async {
    if (_checkMicPermission != null) {
      return _checkMicPermission();
    }
    try {
      final status = await Permission.microphone.status;
      return status.isGranted || status.isLimited;
    } on MissingPluginException {
      final recorder = _recorder ??= AudioRecorder();
      return recorder.hasPermission(request: false);
    } on UnimplementedError {
      final recorder = _recorder ??= AudioRecorder();
      return recorder.hasPermission(request: false);
    }
  }

  Future<bool> _askMicrophonePermission() async {
    if (_requestMicPermission != null) {
      return _requestMicPermission();
    }
    try {
      final status = await Permission.microphone.request();
      return status.isGranted || status.isLimited;
    } on MissingPluginException {
      final recorder = _recorder ??= AudioRecorder();
      return recorder.hasPermission(request: true);
    } on UnimplementedError {
      final recorder = _recorder ??= AudioRecorder();
      return recorder.hasPermission(request: true);
    }
  }

  Future<Directory> _resolveVoiceDirectory() async {
    if (_voiceDirectoryProvider != null) {
      final dir = await _voiceDirectoryProvider();
      if (!dir.existsSync()) {
        await dir.create(recursive: true);
      }
      return dir;
    }
    final base = await getApplicationDocumentsDirectory();
    final voiceDir = Directory('${base.path}${Platform.pathSeparator}voice_notes');
    if (!voiceDir.existsSync()) {
      await voiceDir.create(recursive: true);
    }
    return voiceDir;
  }

  void _clearPlaybackState() {
    _playingMessageId = null;
    _playingPositionMs = 0;
    _playingDurationMs = 0;
    _notifyPlaybackChanged();
  }

  void _notifyPlaybackChanged() {
    if (!_disposed) {
      onPlaybackChanged?.call();
    }
  }

  void _deleteFileQuietly(String path) {
    try {
      final f = File(path);
      if (f.existsSync()) {
        f.deleteSync();
      }
    } catch (_) {}
  }
}
