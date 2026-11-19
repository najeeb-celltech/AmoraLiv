import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amoraliv/features/live/data/live_repository.dart';
import 'package:amoraliv/features/live/presentation/pip_permission_service.dart';
import 'package:amoraliv/features/live/presentation/live_mini_player_service.dart';
import 'package:amoraliv/features/profile/presentation/qr_code_screen.dart';
import 'package:amoraliv/features/profile/presentation/settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<MethodCall> channelCalls = [];

  setUp(() {
    channelCalls.clear();
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.amoraliv.app/pip'),
      (MethodCall methodCall) async {
        channelCalls.add(methodCall);
        switch (methodCall.method) {
          case 'isPipPermissionGranted':
            return true;
          case 'isPipSupported':
            return true;
          case 'updatePipState':
            return true;
          case 'enterPip':
            return true;
          case 'openPipSettings':
            return true;
          case 'setMaxBrightness':
            return true;
          case 'restoreBrightness':
            return true;
          default:
            return null;
        }
      },
    );
    PipPermissionService.initialize();
  });

  tearDown(() {
    LiveMiniPlayerService.instance.close();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.amoraliv.app/pip'),
      null,
    );
  });

  final testRoom = LiveRoom(
    id: 'room_pip_1',
    hostId: 'host_1',
    hostName: 'TestHost',
    hostAvatarFileId: '',
    title: 'Stream Title',
    mode: 'solo',
    status: 'live',
    zegoRoomId: 'zego_room_1',
    viewerCount: 42,
    coHostIds: [],
    startedAt: DateTime.now().toIso8601String(),
    diamondCount: 100,
  );

  test('When PiP mode is ON, isPipModeEnabled returns true and stream registers active', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PipPermissionService.pipPrefKey, true);

    final isEnabled = await PipPermissionService.isPipModeEnabled();
    expect(isEnabled, isTrue);

    LiveMiniPlayerService.instance.registerActiveLiveStream(
      room: testRoom,
      rooms: [testRoom],
      currentIndex: 0,
    );

    expect(LiveMiniPlayerService.instance.hasActiveLiveStream, isTrue);
    expect(LiveMiniPlayerService.instance.activeRoom?.id, equals('room_pip_1'));

    await PipPermissionService.updateNativePipState();

    final updateCalls = channelCalls.where((c) => c.method == 'updatePipState').toList();
    expect(updateCalls.isNotEmpty, isTrue);
    expect(updateCalls.last.arguments['enabled'], isTrue);
  });

  test('When PiP mode is OFF, isPipModeEnabled returns false and updatePipState sends false', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PipPermissionService.pipPrefKey, false);

    final isEnabled = await PipPermissionService.isPipModeEnabled();
    expect(isEnabled, isFalse);

    LiveMiniPlayerService.instance.registerActiveLiveStream(
      room: testRoom,
      rooms: [testRoom],
      currentIndex: 0,
    );

    await PipPermissionService.updateNativePipState();

    final updateCalls = channelCalls.where((c) => c.method == 'updatePipState').toList();
    expect(updateCalls.isNotEmpty, isTrue);
    expect(updateCalls.last.arguments['enabled'], isFalse);
  });

  test('When live stream ends, unregisterActiveLiveStream marks live stream inactive', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PipPermissionService.pipPrefKey, true);

    LiveMiniPlayerService.instance.registerActiveLiveStream(
      room: testRoom,
      rooms: [testRoom],
      currentIndex: 0,
    );
    expect(LiveMiniPlayerService.instance.hasActiveLiveStream, isTrue);
    await Future.delayed(Duration.zero);

    LiveMiniPlayerService.instance.unregisterActiveLiveStream();
    expect(LiveMiniPlayerService.instance.hasActiveLiveStream, isFalse);
    await Future.delayed(Duration.zero);

    final updateCalls = channelCalls.where((c) => c.method == 'updatePipState').toList();
    expect(updateCalls.last.arguments['enabled'], isFalse);
  });

  test('Native PiP value notifier updates when onPipModeChanged is received', () async {
    expect(PipPermissionService.isInNativePipMode.value, isFalse);

    // Simulate native platform message
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      'com.amoraliv.app/pip',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('onPipModeChanged', true),
      ),
      (data) {},
    );

    expect(PipPermissionService.isInNativePipMode.value, isTrue);

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      'com.amoraliv.app/pip',
      const StandardMethodCodec().encodeMethodCall(
        const MethodCall('onPipModeChanged', false),
      ),
      (data) {},
    );

    expect(PipPermissionService.isInNativePipMode.value, isFalse);
  });

  testWidgets('When PiP mode is ON, showMiniPlayer displays mini player and close removes it', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PipPermissionService.pipPrefKey, true);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                LiveMiniPlayerService.instance.showMiniPlayer(
                  context: context,
                  room: testRoom,
                );
              },
              child: const Text('Minimize'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Minimize'));
    await tester.pumpAndSettle();

    expect(LiveMiniPlayerService.instance.isShowing, isTrue);
    expect(LiveMiniPlayerService.instance.currentRoom?.id, equals('room_pip_1'));
    expect(find.byType(LiveFloatingMiniPlayer), findsOneWidget);

    LiveMiniPlayerService.instance.close();
    await tester.pumpAndSettle();

    expect(LiveMiniPlayerService.instance.isShowing, isFalse);
    expect(LiveMiniPlayerService.instance.currentRoom, isNull);
    expect(find.byType(LiveFloatingMiniPlayer), findsNothing);
  });

  testWidgets('When PiP mode is OFF, showMiniPlayer does NOT show mini player', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PipPermissionService.pipPrefKey, false);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                LiveMiniPlayerService.instance.showMiniPlayer(
                  context: context,
                  room: testRoom,
                );
              },
              child: const Text('Minimize'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Minimize'));
    await tester.pumpAndSettle();

    expect(LiveMiniPlayerService.instance.isShowing, isFalse);
    expect(LiveMiniPlayerService.instance.currentRoom, isNull);
    expect(find.byType(LiveFloatingMiniPlayer), findsNothing);
  });

  testWidgets('SettingsScreen PiP toggle directly opens phone permission without in-app modal on enable and disable', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PipPermissionService.pipPrefKey, false);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify toggle exists
    expect(find.text('Picture-in-Picture mode'), findsOneWidget);

    // Tap the toggle to enable
    await tester.tap(find.text('Picture-in-Picture mode'));
    await tester.pumpAndSettle();

    // Verify NO modal/AlertDialog was shown in the app
    expect(find.byType(AlertDialog), findsNothing);

    // Verify phone's permission settings were opened directly
    final openCalls = channelCalls.where((c) => c.method == 'openPipSettings').toList();
    expect(openCalls.isNotEmpty, isTrue);

    // Now tap again to disable
    channelCalls.clear();
    await tester.tap(find.text('Picture-in-Picture mode'));
    await tester.pumpAndSettle();

    // Verify NO modal was shown
    expect(find.byType(AlertDialog), findsNothing);

    // Verify phone's permission settings were opened to disable from phone too
    final disableCalls = channelCalls.where((c) => c.method == 'openPipSettings').toList();
    expect(disableCalls.isNotEmpty, isTrue);
  });

  testWidgets('Host live mini player displays host profile image instead of another creator avatar', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PipPermissionService.pipPrefKey, true);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                LiveMiniPlayerService.instance.showMiniPlayer(
                  context: context,
                  room: testRoom,
                  isHost: true,
                  popCurrentRoute: false,
                  force: true,
                );
              },
              child: const Text('HostMinimize'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('HostMinimize'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(LiveFloatingMiniPlayer), findsOneWidget);

    final koalaImageFinder = find.descendant(
      of: find.byType(ClipOval),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == 'assets/images/koala_profile_cover.jpg',
      ),
    );
    expect(koalaImageFinder, findsOneWidget);

    LiveMiniPlayerService.instance.close();
    await tester.pump();
  });

  testWidgets('Opening My Amora Code (QrCodeScreen) boosts brightness and closing restores it', (tester) async {
    channelCalls.clear();

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const QrCodeScreen(
                        profile: null,
                        referralCode: 'AMORA123',
                      ),
                    ),
                  );
                },
                child: const Text('OpenAmoraCode'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('OpenAmoraCode'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('My Amora Code'), findsOneWidget);
    expect(
      channelCalls.any((c) => c.method == 'setMaxBrightness'),
      isTrue,
    );

    // Pop QrCodeScreen via back button -> should restore brightness.
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(
      channelCalls.any((c) => c.method == 'restoreBrightness'),
      isTrue,
    );
  });
}
