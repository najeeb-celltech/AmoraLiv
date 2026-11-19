import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';

import 'package:amoraliv/features/chat/presentation/chat_voice_controller.dart';

class _FakeAudioRecorder extends Fake implements AudioRecorder {
  _FakeAudioRecorder({
    this.throwOnFirstStart = false,
    this.returnFileUriOnStop = false,
  });

  final bool throwOnFirstStart;
  final bool returnFileUriOnStop;
  int startCalls = 0;
  bool started = false;
  bool cancelled = false;
  bool disposed = false;
  String? lastPath;
  RecordConfig? lastConfig;

  @override
  Future<void> start(RecordConfig config, {required String path}) async {
    startCalls++;
    if (throwOnFirstStart && startCalls == 1) {
      throw Exception('Simulated legacy MediaRecorder failure');
    }
    started = true;
    lastConfig = config;
    lastPath = path;
    final f = File(path);
    await f.writeAsBytes(const [0, 1, 2, 3, 4, 5, 6, 7]);
  }

  @override
  Future<String?> stop() async {
    started = false;
    if (returnFileUriOnStop && lastPath != null) {
      return Uri.file(lastPath!).toString();
    }
    return lastPath;
  }

  @override
  Future<void> cancel() async {
    started = false;
    cancelled = true;
    if (lastPath != null) {
      final f = File(lastPath!);
      if (f.existsSync()) {
        f.deleteSync();
      }
    }
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

class _FakeAudioPlayer extends Fake implements AudioPlayer {
  final positionCtrl = StreamController<Duration>.broadcast();
  final durationCtrl = StreamController<Duration>.broadcast();
  final completeCtrl = StreamController<void>.broadcast();

  Source? lastPlayedSource;
  double? lastVolume;
  int stopCalls = 0;
  int playCalls = 0;
  bool disposed = false;

  @override
  Stream<Duration> get onPositionChanged => positionCtrl.stream;

  @override
  Stream<Duration> get onDurationChanged => durationCtrl.stream;

  @override
  Stream<void> get onPlayerComplete => completeCtrl.stream;

  @override
  Future<void> setReleaseMode(ReleaseMode releaseMode) async {}

  @override
  Future<void> setAudioContext(AudioContext ctx) async {}

  @override
  Future<void> setVolume(double volume) async {
    lastVolume = volume;
  }

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    playCalls++;
    lastPlayedSource = source;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await positionCtrl.close();
    await durationCtrl.close();
    await completeCtrl.close();
  }
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('amoraliv_voice_test_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('records m4a file when permission granted and returns recorded path on stop',
      () async {
    final recorder = _FakeAudioRecorder();
    final controller = ChatVoiceController(
      recorder: recorder,
      checkMicPermission: () async => true,
      voiceDirectoryProvider: () async => tempDir,
    );

    final startRes = await controller.startRecording();
    expect(startRes, VoiceStartResult.started);
    expect(recorder.started, isTrue);
    expect(recorder.lastConfig?.encoder, AudioEncoder.aacLc);
    expect(recorder.lastConfig?.androidConfig.useLegacy, isTrue);
    expect(recorder.lastConfig?.androidConfig.manageBluetooth, isFalse);
    expect(recorder.lastConfig?.androidConfig.audioSource, AndroidAudioSource.mic);
    expect(recorder.lastPath, endsWith('.m4a'));

    final recordedPath = await controller.stopRecording();
    expect(recordedPath, isNotNull);
    expect(File(recordedPath!).existsSync(), isTrue);
    expect(File(recordedPath).lengthSync(), greaterThan(0));

    await controller.dispose();
    expect(recorder.disposed, isTrue);
  });

  test('does not record when microphone permission is denied', () async {
    final recorder = _FakeAudioRecorder();
    final controller = ChatVoiceController(
      recorder: recorder,
      checkMicPermission: () async => false,
      requestMicPermission: () async => false,
      voiceDirectoryProvider: () async => tempDir,
    );

    final res = await controller.startRecording();
    expect(res, VoiceStartResult.permissionDenied);
    expect(recorder.started, isFalse);
    expect(await controller.stopRecording(), isNull);

    await controller.dispose();
  });

  test('reports permissionRequestedInterrupted when dialog just granted permission',
      () async {
    final recorder = _FakeAudioRecorder();
    final controller = ChatVoiceController(
      recorder: recorder,
      checkMicPermission: () async => false,
      requestMicPermission: () async => true,
      voiceDirectoryProvider: () async => tempDir,
    );

    final res = await controller.startRecording();
    expect(res, VoiceStartResult.permissionRequestedInterrupted);
    expect(recorder.started, isFalse);

    await controller.dispose();
  });

  test('cancelRecording stops recorder and deletes partial file', () async {
    final recorder = _FakeAudioRecorder();
    final controller = ChatVoiceController(
      recorder: recorder,
      checkMicPermission: () async => true,
      voiceDirectoryProvider: () async => tempDir,
    );

    await controller.startRecording();
    final path = recorder.lastPath!;
    expect(File(path).existsSync(), isTrue);

    await controller.cancelRecording();
    expect(recorder.cancelled, isTrue);
    expect(File(path).existsSync(), isFalse);

    await controller.dispose();
  });

  test(
      'plays local audio file at full volume, tracks progress/completion, switches messages, and toggles stop',
      () async {
    final fileA = File('${tempDir.path}${Platform.pathSeparator}a.m4a');
    final fileB = File('${tempDir.path}${Platform.pathSeparator}b.m4a');
    await fileA.writeAsBytes(const [1, 2, 3, 4]);
    await fileB.writeAsBytes(const [5, 6, 7, 8]);

    final player = _FakeAudioPlayer();
    var notifications = 0;
    final controller = ChatVoiceController(
      player: player,
      onPlaybackChanged: () => notifications++,
    );

    // 1. Play message A
    final resA = await controller.togglePlay(
      messageId: 'msg_a',
      mediaSource: fileA.path,
      fallbackDurationSec: 4,
    );
    expect(resA, VoicePlayResult.playing);
    expect(controller.playingMessageId, 'msg_a');
    expect(player.lastVolume, 1.0);
    expect(player.lastPlayedSource, isA<DeviceFileSource>());
    expect((player.lastPlayedSource as DeviceFileSource).path, fileA.path);

    // Emit duration and position updates
    player.durationCtrl.add(const Duration(milliseconds: 4200));
    player.positionCtrl.add(const Duration(milliseconds: 1500));
    await Future<void>.delayed(Duration.zero);
    expect(controller.playingDurationMs, 4200);
    expect(controller.playingPositionMs, 1500);
    expect(notifications, greaterThan(0));

    // 2. Switch directly to message B
    final resB = await controller.togglePlay(
      messageId: 'msg_b',
      mediaSource: fileB.path,
      fallbackDurationSec: 2,
    );
    expect(resB, VoicePlayResult.playing);
    expect(controller.playingMessageId, 'msg_b');
    expect((player.lastPlayedSource as DeviceFileSource).path, fileB.path);

    // 3. Tapping same playing message stops playback
    final resStop = await controller.togglePlay(
      messageId: 'msg_b',
      mediaSource: fileB.path,
      fallbackDurationSec: 2,
    );
    expect(resStop, VoicePlayResult.stopped);
    expect(controller.playingMessageId, isNull);

    // 4. Natural completion resets playback state
    await controller.togglePlay(
      messageId: 'msg_a',
      mediaSource: fileA.path,
      fallbackDurationSec: 4,
    );
    expect(controller.playingMessageId, 'msg_a');
    player.completeCtrl.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(controller.playingMessageId, isNull);
    expect(controller.playingPositionMs, 0);

    // 5. Missing media source returns noAudioFile
    final resMissing = await controller.togglePlay(
      messageId: 'msg_old',
      mediaSource: null,
      fallbackDurationSec: 3,
    );
    expect(resMissing, VoicePlayResult.noAudioFile);

    await controller.dispose();
    expect(player.disposed, isTrue);
  });

  test('startRecording gracefully reports unavailable when platform plugins are absent',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final controller = ChatVoiceController();
    final res = await controller.startRecording();
    expect(res, VoiceStartResult.unavailable);
    expect(controller.lastStartResult, VoiceStartResult.unavailable);
    expect(await controller.stopRecording(), isNull);
    await controller.dispose();
  });

  testWidgets('startRecording inside testWidgets resolves to unavailable',
      (tester) async {
    final controller = ChatVoiceController();
    final res = await controller.startRecording();
    expect(res, VoiceStartResult.unavailable);
    expect(controller.lastStartResult, VoiceStartResult.unavailable);
    expect(await controller.stopRecording(), isNull);
    await controller.dispose();
  });

  test('normalizes file:// URIs returned by recorder.stop and passed to togglePlay',
      () async {
    final recorder = _FakeAudioRecorder(returnFileUriOnStop: true);
    final player = _FakeAudioPlayer();
    final controller = ChatVoiceController(
      recorder: recorder,
      player: player,
      checkMicPermission: () async => true,
      voiceDirectoryProvider: () async => tempDir,
    );

    final startRes = await controller.startRecording();
    expect(startRes, VoiceStartResult.started);

    final recordedPath = await controller.stopRecording();
    expect(recordedPath, isNotNull);
    expect(recordedPath, isNot(startsWith('file://')));
    expect(File(recordedPath!).existsSync(), isTrue);

    final playRes = await controller.togglePlay(
      messageId: 'msg_uri',
      mediaSource: Uri.file(recordedPath).toString(),
      fallbackDurationSec: 2,
    );
    expect(playRes, VoicePlayResult.playing);
    expect(player.lastPlayedSource, isA<DeviceFileSource>());
    expect((player.lastPlayedSource as DeviceFileSource).path, recordedPath);

    await controller.dispose();
  });

  test('falls back to non-legacy AndroidConfig when primary recorder start fails',
      () async {
    final recorder = _FakeAudioRecorder(throwOnFirstStart: true);
    final controller = ChatVoiceController(
      recorder: recorder,
      checkMicPermission: () async => true,
      voiceDirectoryProvider: () async => tempDir,
    );

    final startRes = await controller.startRecording();
    expect(startRes, VoiceStartResult.started);
    expect(recorder.startCalls, 2);
    expect(recorder.lastConfig?.androidConfig.useLegacy, isFalse);
    expect(recorder.lastConfig?.androidConfig.manageBluetooth, isFalse);

    final recordedPath = await controller.stopRecording();
    expect(recordedPath, isNotNull);
    expect(File(recordedPath!).existsSync(), isTrue);

    await controller.dispose();
  });

  test('returns noAudioFile for missing local voice file path', () async {
    final player = _FakeAudioPlayer();
    final controller = ChatVoiceController(player: player);

    final res = await controller.togglePlay(
      messageId: 'msg_missing_local',
      mediaSource: '${tempDir.path}${Platform.pathSeparator}does_not_exist.m4a',
      fallbackDurationSec: 3,
    );
    expect(res, VoicePlayResult.noAudioFile);
    expect(player.playCalls, 0);

    await controller.dispose();
  });
}
