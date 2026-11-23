import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/live/data/live_repository.dart';
import 'package:amoraliv/features/live/presentation/live_creator_profile_sheet.dart';
import 'package:amoraliv/features/live/presentation/live_discover_screen.dart';
import 'package:amoraliv/features/live/presentation/live_swipe_screen.dart';
import 'package:amoraliv/features/live/presentation/pip_permission_service.dart';
import 'package:amoraliv/features/live/presentation/live_mini_player_service.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';
import 'package:amoraliv/features/profile/presentation/qr_code_screen.dart';
import 'package:amoraliv/features/profile/presentation/settings_screen.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/profile/presentation/profile_post_viewer_screen.dart';
import 'package:amoraliv/features/wallet/data/wallet_repository.dart';
import 'package:amoraliv/features/wallet/presentation/wallet_providers.dart';

class _FakeExploreLiveRepo extends Fake implements LiveRepository {
  @override
  String avatarUrl(String? fileId) => '';

  @override
  Future<({List<LiveRoom> rooms, String? nextCursor})> listRooms({
    String scope = 'explore',
    double? lat,
    double? lng,
    int limit = 8,
    String? cursor,
  }) async =>
      (rooms: <LiveRoom>[], nextCursor: null);

  @override
  Future<List<LiveGift>> catalog() async => <LiveGift>[];

  @override
  Future<bool> heartbeat(
    String roomId, {
    List<String>? coHostIds,
    int? viewerCount,
  }) async =>
      true;
}

class _FakeExploreProfileRepo extends Fake implements ProfileRepository {
  @override
  models.Document? peekMine() => null;

  @override
  Future<models.Document?> loadMyProfile({bool force = false}) async => null;

  @override
  Future<models.Document?> profileFor(String authId) async => null;

  @override
  void addListener(void Function(models.Document?) listener) {}

  @override
  void removeListener(void Function(models.Document?) listener) {}
}

class _FakeExploreWalletRepo extends Fake implements WalletRepository {
  @override
  Future<WalletState> loadWallet() async => WalletState(
        coinBalance: 0,
        earningsCoins: 0,
        lifetimeSpent: 0,
        lifetimeEarned: 0,
      );
}

class _FakeExploreSocialRepo extends Fake implements SocialRepository {
  @override
  Future<bool> isFollowing(String userId) async => false;
}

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

  testWidgets(
    'Playing live from Explore skips Connecting to live loading and minimizes into mini player on back',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(PipPermissionService.pipPrefKey, true);

      await sl.reset();
      sl.registerSingleton<LiveRepository>(_FakeExploreLiveRepo());
      sl.registerSingleton<ProfileRepository>(_FakeExploreProfileRepo());
      sl.registerSingleton<WalletRepository>(_FakeExploreWalletRepo());
      sl.registerSingleton<SocialRepository>(_FakeExploreSocialRepo());
      addTearDown(() async {
        LiveMiniPlayerService.instance.close();
        await sl.reset();
      });

      tester.view.physicalSize = const Size(412 * 2, 915 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            walletRepositoryProvider.overrideWithValue(_FakeExploreWalletRepo()),
          ],
          child: const MaterialApp(
            home: LiveDiscoverScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Tap Paul's Explore card (tapping the card body/viewer badge opens the live stream; tapping name opens profile).
      await tester.tap(find.text('350').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(LiveSwipeScreen), findsOneWidget);
      expect(LiveMiniPlayerService.instance.activeRoom?.hostName, equals('Paul'));
      expect(LiveMiniPlayerService.instance.activeRoom?.zegoRoomId, isEmpty);

      // Verify the "Connecting to live..." overlay is already hidden (opacity 0.0).
      final connectingOpacity = tester.widget<AnimatedOpacity>(
        find.ancestor(
          of: find.text('Connecting to live...'),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(connectingOpacity.opacity, equals(0.0));

      // Press system back -> minimizes into LiveFloatingMiniPlayer with empty zegoRoomId (same as For You / Following).
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(LiveSwipeScreen), findsNothing);
      expect(LiveMiniPlayerService.instance.isShowing, isTrue);
      expect(LiveMiniPlayerService.instance.currentRoom?.hostName, equals('Paul'));
      expect(LiveMiniPlayerService.instance.currentRoom?.zegoRoomId, isEmpty);
      expect(find.byType(LiveFloatingMiniPlayer), findsOneWidget);

      LiveMiniPlayerService.instance.close();
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'My Amora Code brightness only applies while My Amora Code is the active top route and never affects other routes',
    (tester) async {
      channelCalls.clear();
      final navKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            navigatorKey: navKey,
            navigatorObservers: [qrCodeRouteObserver],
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
                  child: const Text('OpenCode'),
                ),
              ),
            ),
          ),
        ),
      );

      // 1. Open My Amora Code -> setMaxBrightness called once.
      await tester.tap(find.text('OpenCode'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        channelCalls.where((c) => c.method == 'setMaxBrightness').length,
        equals(1),
      );
      expect(
        channelCalls.where((c) => c.method == 'restoreBrightness').length,
        equals(0),
      );

      // 2. Push another page on top of My Amora Code -> brightness immediately restored!
      channelCalls.clear();
      navKey.currentState!.push(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('Other Page')),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Other Page'), findsOneWidget);
      expect(
        channelCalls.where((c) => c.method == 'restoreBrightness').length,
        equals(1),
      );
      expect(
        channelCalls.where((c) => c.method == 'setMaxBrightness').length,
        equals(0),
      );

      // 3. App lifecycle pause/resume while on Other Page must NOT alter brightness.
      channelCalls.clear();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(
        channelCalls.where((c) => c.method == 'setMaxBrightness'),
        isEmpty,
      );
      expect(
        channelCalls.where((c) => c.method == 'restoreBrightness'),
        isEmpty,
      );

      // 4. Pop Other Page returning to My Amora Code -> brightness boosted again.
      navKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        channelCalls.where((c) => c.method == 'setMaxBrightness').length,
        equals(1),
      );

      // 5. Pop My Amora Code -> brightness restored and stays normal on resume.
      channelCalls.clear();
      navKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        channelCalls.where((c) => c.method == 'restoreBrightness').length,
        equals(1),
      );

      channelCalls.clear();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(
        channelCalls.where((c) => c.method == 'setMaxBrightness'),
        isEmpty,
      );
    },
  );

  testWidgets(
    'Opening creator video/post in ProfilePostViewerScreen suppresses PiP and pressing back does NOT open mini player',
    (tester) async {
      channelCalls.clear();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(PipPermissionService.pipPrefKey, true);

      // Register an active live stream as if watching a live
      LiveMiniPlayerService.instance.registerActiveLiveStream(
        room: testRoom,
        rooms: [testRoom],
        currentIndex: 0,
      );
      expect(LiveMiniPlayerService.instance.hasActiveLiveStream, isTrue);

      final navKey = GlobalKey<NavigatorState>();
      final dummyPost = FeedPost(
        id: 'post_1',
        authorId: 'auth_1',
        authorName: 'CreatorJenni',
        authorAvatarFileId: 'assets/images/admin_1.png',
        imageFileId: 'assets/images/live/creator_media_01.jpg',
        caption: 'Beach day',
        likeCount: 120,
        commentCount: 10,
        liked: false,
        createdAt: DateTime.now().toIso8601String(),
        kind: 'video',
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            navigatorKey: navKey,
            navigatorObservers: [livePipRouteObserver],
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ProfilePostViewerScreen(
                          post: dummyPost,
                          authorName: 'CreatorJenni',
                          authorAvatar: 'assets/images/admin_1.png',
                        ),
                      ),
                    );
                  },
                  child: const Text('OpenPost'),
                ),
              ),
            ),
          ),
        ),
      );

      // 1. Before opening post viewer, live stream PiP was eligible
      expect(LiveMiniPlayerService.instance.isPipSuppressed, isFalse);

      // 2. Open creator\'s video post
      channelCalls.clear();
      await tester.tap(find.text('OpenPost'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(ProfilePostViewerScreen), findsOneWidget);
      // PiP must be suppressed while viewing post / video!
      expect(LiveMiniPlayerService.instance.isPipSuppressed, isTrue);
      expect(LiveMiniPlayerService.instance.isNativePipEligible, isFalse);

      // updatePipState must have sent enabled: false
      final updateCalls = channelCalls.where((c) => c.method == 'updatePipState').toList();
      expect(updateCalls.isNotEmpty, isTrue);
      expect(updateCalls.last.arguments['enabled'], isFalse);

      // 3. User presses Back on post viewer screen
      channelCalls.clear();
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Post viewer popped cleanly
      expect(find.byType(ProfilePostViewerScreen), findsNothing);
      // Mini player must NOT have been shown!
      expect(LiveMiniPlayerService.instance.isShowing, isFalse);
      expect(find.byType(LiveFloatingMiniPlayer), findsNothing);

      // PiP suppression ended
      expect(LiveMiniPlayerService.instance.isPipSuppressed, isFalse);
    },
  );

  testWidgets(
    'Opening ProfilePostViewerScreen closes any active floating live mini player so it never lingers',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(PipPermissionService.pipPrefKey, true);

      final navKey = GlobalKey<NavigatorState>();
      final dummyPost = FeedPost(
        id: 'post_video_2',
        authorId: 'auth_2',
        authorName: 'CreatorMark',
        authorAvatarFileId: 'assets/images/admin_1.png',
        imageFileId: 'assets/images/live/creator_media_02.jpg',
        caption: 'City walk',
        likeCount: 50,
        commentCount: 5,
        liked: false,
        createdAt: DateTime.now().toIso8601String(),
        kind: 'video',
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            navigatorKey: navKey,
            navigatorObservers: [livePipRouteObserver],
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    LiveMiniPlayerService.instance.showMiniPlayer(
                      context: context,
                      room: testRoom,
                      popCurrentRoute: false,
                      force: true,
                    );
                  },
                  child: const Text('StartMiniPlayer'),
                ),
              ),
            ),
          ),
        ),
      );

      // Start floating mini player
      await tester.tap(find.text('StartMiniPlayer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(LiveMiniPlayerService.instance.isShowing, isTrue);
      expect(find.byType(LiveFloatingMiniPlayer), findsOneWidget);

      // Push ProfilePostViewerScreen
      navKey.currentState!.push(
        MaterialPageRoute(
          builder: (_) => ProfilePostViewerScreen(
            post: dummyPost,
            authorName: 'CreatorMark',
            authorAvatar: 'assets/images/admin_1.png',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Floating mini player was automatically closed!
      expect(LiveMiniPlayerService.instance.isShowing, isFalse);
      expect(find.byType(LiveFloatingMiniPlayer), findsNothing);

      // Pop back
      navKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Mini player remains closed!
      expect(LiveMiniPlayerService.instance.isShowing, isFalse);
      expect(find.byType(LiveFloatingMiniPlayer), findsNothing);
    },
  );

  testWidgets(
    'Exploring creator profile All/Videos tabs -> opening post -> pressing Back keeps PiP disabled until returning to Live stream',
    (tester) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(PipPermissionService.pipPrefKey, true);

      await sl.reset();
      sl.registerSingleton<SocialRepository>(_FakeExploreSocialRepo());
      addTearDown(() async {
        LiveMiniPlayerService.instance.close();
        await sl.reset();
      });

      LiveMiniPlayerService.instance.registerActiveLiveStream(
        room: testRoom,
        rooms: [testRoom],
        currentIndex: 0,
      );
      await PipPermissionService.updateNativePipState();

      final navKey = GlobalKey<NavigatorState>();
      final dummyPost = FeedPost(
        id: 'post_video_3',
        authorId: 'host_1',
        authorName: 'TestHost',
        authorAvatarFileId: 'assets/images/admin_1.png',
        imageFileId: 'assets/images/live/creator_media_02.jpg',
        caption: 'City skyline sunset',
        likeCount: 248,
        commentCount: 18,
        liked: false,
        createdAt: DateTime.now().toIso8601String(),
        kind: 'video',
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            navigatorKey: navKey,
            navigatorObservers: [livePipRouteObserver],
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => LiveCreatorProfileSheet(
                        room: testRoom,
                        isFollowing: false,
                        onToggleFollow: () {},
                        onOpenMessage: () {},
                        onSendRose: () {},
                      ),
                    );
                  },
                  child: const Text('OpenCreatorSheet'),
                ),
              ),
            ),
          ),
        ),
      );

      // 1. Open creator profile sheet (All / Videos tabs)
      channelCalls.clear();
      await tester.tap(find.text('OpenCreatorSheet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(LiveCreatorProfileSheet), findsOneWidget);
      expect(LiveMiniPlayerService.instance.isPipSuppressed, isTrue);
      expect(LiveMiniPlayerService.instance.isNativePipEligible, isFalse);
      expect(
        channelCalls.where((c) => c.method == 'updatePipState').last.arguments['enabled'],
        isFalse,
      );

      // 2. Open post/video from All/Videos
      channelCalls.clear();
      navKey.currentState!.push(
        MaterialPageRoute(
          builder: (_) => ProfilePostViewerScreen(
            post: dummyPost,
            authorName: 'TestHost',
            authorAvatar: 'assets/images/admin_1.png',
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(ProfilePostViewerScreen), findsOneWidget);
      expect(LiveMiniPlayerService.instance.isPipSuppressed, isTrue);
      expect(LiveMiniPlayerService.instance.isNativePipEligible, isFalse);

      // 3. Press system Back from post/video -> lands back on Creator Profile Sheet (All/Videos)
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(find.byType(ProfilePostViewerScreen), findsNothing);
      expect(find.byType(LiveCreatorProfileSheet), findsOneWidget);
      // Mini player must NOT activate, and native PiP must remain disabled while on creator profile!
      expect(LiveMiniPlayerService.instance.isShowing, isFalse);
      expect(LiveMiniPlayerService.instance.isPipSuppressed, isTrue);
      expect(LiveMiniPlayerService.instance.isNativePipEligible, isFalse);

      // 4. Close Creator Profile Sheet returning to Live stream -> PiP eligibility restored
      channelCalls.clear();
      navKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(find.byType(LiveCreatorProfileSheet), findsNothing);
      expect(LiveMiniPlayerService.instance.isPipSuppressed, isFalse);
      expect(LiveMiniPlayerService.instance.isNativePipEligible, isTrue);
      expect(
        channelCalls.where((c) => c.method == 'updatePipState').last.arguments['enabled'],
        isTrue,
      );
    },
  );
}
