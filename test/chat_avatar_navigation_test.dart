import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:amoraliv/features/calls/data/calls_repository.dart';
import 'package:amoraliv/features/chat/data/chat_repository.dart';
import 'package:amoraliv/features/chat/presentation/chat_thread_screen.dart';
import 'package:amoraliv/features/history/presentation/history_screen.dart';
import 'package:amoraliv/features/live/data/live_repository.dart';
import 'package:amoraliv/features/live/presentation/live_room_screen.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/social/presentation/profile_view_screen.dart';
import 'package:amoraliv/features/wallet/data/wallet_repository.dart';

class _FakeChatRepo extends Fake implements ChatRepository {
  @override
  Future<List<ChatThread>> listMyThreads({int limit = 20}) async => [
        ChatThread(
          id: 'th_nicole',
          boyId: 'my_auth_id',
          girlId: 'creator_nicole',
          otherAuthId: 'creator_nicole',
          lastMessagePreview: 'Preview from Nicole',
          lastMessageAt: DateTime.now(),
          unread: 0,
        ),
        ChatThread(
          id: 'th_maya',
          boyId: 'my_auth_id',
          girlId: 'mock_maya',
          otherAuthId: 'mock_maya',
          lastMessagePreview: 'Preview from Maya',
          lastMessageAt: DateTime.now().subtract(const Duration(minutes: 5)),
          unread: 0,
        ),
      ];

  @override
  Future<String> displayNameFor(String authId) async =>
      ChatRepository.nameFor(authId);

  @override
  Future<ChatThread> openThreadWith(
    String otherAuthId, {
    String? displayName,
    String? avatarUrl,
    String? assetAvatar,
    bool? isOnline,
  }) async =>
      ChatThread(
        id: 'th_$otherAuthId',
        boyId: 'my_auth_id',
        girlId: otherAuthId,
        otherAuthId: otherAuthId,
        lastMessagePreview: 'Hello',
        lastMessageAt: DateTime.now(),
        unread: 0,
      );

  @override
  Future<List<ChatMessage>> loadMessages(
    String threadId, {
    int limit = 50,
  }) async =>
      [];
}

class _FakeProfileRepo extends Fake implements ProfileRepository {
  @override
  void addListener(void Function(models.Document?) listener) {}

  @override
  void removeListener(void Function(models.Document?) listener) {}
  @override
  models.Document? peekMine() => null;

  @override
  Future<models.Document?> loadMyProfile({bool force = false}) async => null;

  @override
  Future<models.Document?> profileFor(String authId) async => null;

  @override
  Future<({DateTime? lastActiveAt, String? presenceStatus})> presenceFor(
    String authId,
  ) async =>
      (lastActiveAt: null, presenceStatus: 'online');
}

class _FakeSocialRepo extends Fake implements SocialRepository {
  @override
  String avatarUrl(String? fileId) => '';
}

class _FakeWalletRepo extends Fake implements WalletRepository {
  @override
  Future<WalletState> loadWallet() async => WalletState(
        coinBalance: 500,
        earningsCoins: 0,
        lifetimeSpent: 0,
        lifetimeEarned: 0,
      );

  @override
  Future<List<CoinPackage>> listPackages({bool force = false}) async => [];
}

class _FakeLiveRepo extends Fake implements LiveRepository {
  @override
  Future<List<LiveGift>> catalog() async => [];

  @override
  Future<({List<LiveRoom> rooms, String? nextCursor})> listRooms({
    String scope = 'explore',
    double? lat,
    double? lng,
    int limit = 4,
    String? cursor,
  }) async =>
      (rooms: <LiveRoom>[], nextCursor: null);
}

class _FakeCallsRepo extends Fake implements CallsRepository {
  @override
  Future<List<CallHistoryItem>> loadHistory({int limit = 12}) async => [];
}

class _FakeVideoPlayerPlatform extends VideoPlayerPlatform {
  @override
  Future<void> init() async {}

  @override
  Future<void> dispose(int playerId) async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async => 1;

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) =>
      const Stream<VideoEvent>.empty();

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> play(int playerId) async {}

  @override
  Future<void> pause(int playerId) async {}

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const SizedBox.shrink();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    VideoPlayerPlatform.instance = _FakeVideoPlayerPlatform();
    SharedPreferences.setMockInitialValues({});
    for (final unregister in [
      () {
        if (sl.isRegistered<ChatRepository>()) sl.unregister<ChatRepository>();
      },
      () {
        if (sl.isRegistered<ProfileRepository>()) {
          sl.unregister<ProfileRepository>();
        }
      },
      () {
        if (sl.isRegistered<SocialRepository>()) {
          sl.unregister<SocialRepository>();
        }
      },
      () {
        if (sl.isRegistered<WalletRepository>()) {
          sl.unregister<WalletRepository>();
        }
      },
      () {
        if (sl.isRegistered<LiveRepository>()) sl.unregister<LiveRepository>();
      },
      () {
        if (sl.isRegistered<CallsRepository>()) {
          sl.unregister<CallsRepository>();
        }
      },
    ]) {
      unregister();
    }

    sl.registerSingleton<ChatRepository>(_FakeChatRepo());
    sl.registerSingleton<ProfileRepository>(_FakeProfileRepo());
    sl.registerSingleton<SocialRepository>(_FakeSocialRepo());
    sl.registerSingleton<WalletRepository>(_FakeWalletRepo());
    sl.registerSingleton<LiveRepository>(_FakeLiveRepo());
    sl.registerSingleton<CallsRepository>(_FakeCallsRepo());
  });

  Widget wrap(Widget child) {
    return ProviderScope(
      child: MaterialApp(
        theme: buildLightTheme(),
        home: child,
      ),
    );
  }

  testWidgets(
      'HistoryScreen chat row avatar for live user opens ChatThreadScreen',
      (tester) async {
    await tester.pumpWidget(wrap(const HistoryScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final nicoleRow = find.ancestor(
      of: find.text('Preview from Nicole'),
      matching: find.byType(InkWell),
    );
    expect(nicoleRow, findsOneWidget);
    final nicoleAvatar = find
        .descendant(
          of: nicoleRow,
          matching: find.byType(Stack),
        )
        .first;
    await tester.tap(nicoleAvatar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(ChatThreadScreen), findsOneWidget);
    expect(find.byType(LiveRoomScreen), findsNothing);
    expect(
      tester.widget<ChatThreadScreen>(find.byType(ChatThreadScreen)).otherAuthId,
      'creator_nicole',
    );
  });

  testWidgets(
      'HistoryScreen chat row avatar for non-live user opens ChatThreadScreen',
      (tester) async {
    await tester.pumpWidget(wrap(const HistoryScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final mayaRow = find.ancestor(
      of: find.text('Preview from Maya'),
      matching: find.byType(InkWell),
    );
    expect(mayaRow, findsOneWidget);
    final mayaAvatar = find
        .descendant(
          of: mayaRow,
          matching: find.byType(Stack),
        )
        .first;
    await tester.tap(mayaAvatar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(ChatThreadScreen), findsOneWidget);
    expect(find.byType(ProfileViewScreen), findsNothing);
    expect(
      tester.widget<ChatThreadScreen>(find.byType(ChatThreadScreen)).otherAuthId,
      'mock_maya',
    );
  });

  testWidgets(
      'HistoryScreen row text and top horizontal row still open ChatThreadScreen',
      (tester) async {
    await tester.pumpWidget(wrap(const HistoryScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Row preview text still opens ChatThreadScreen
    await tester.tap(find.text('Preview from Nicole'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ChatThreadScreen), findsOneWidget);

    // Pop back cleanly
    Navigator.of(tester.element(find.byType(ChatThreadScreen))).pop();
    await tester.pumpAndSettle();
    expect(find.byType(ChatThreadScreen), findsNothing);

    // Top horizontal active carousel item for live user Nicole still opens ChatThreadScreen
    final topCarouselItem = find.ancestor(
      of: find.text('Nicole').first,
      matching: find.byType(GestureDetector),
    ).first;
    await tester.tap(topCarouselItem);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(ChatThreadScreen), findsOneWidget);
  });

  testWidgets(
      'ChatThreadScreen header avatar opens LiveRoomScreen when user is live',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        const ChatThreadScreen(
          otherAuthId: 'creator_nicole',
          otherDisplayName: 'Nicole',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final liveHeaderAvatar = find.descendant(
      of: find.byType(ChatThreadScreen),
      matching: find.byWidgetPredicate(
        (w) => w is GestureDetector && w.child is Stack,
      ),
    ).first;
    await tester.tap(liveHeaderAvatar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(LiveRoomScreen), findsOneWidget);
    expect(
      tester.widget<LiveRoomScreen>(find.byType(LiveRoomScreen)).room.hostId,
      'creator_nicole',
    );
    expect(
      tester.widget<LiveRoomScreen>(find.byType(LiveRoomScreen)).fastExitOnBack,
      isTrue,
    );

    // Pressing back inside LiveRoomScreen closes immediately and cleanly to ChatThreadScreen
    await tester.tap(
      find.descendant(
        of: find.byType(LiveRoomScreen),
        matching: find.byIcon(Icons.arrow_back_ios_new_rounded),
      ),
    );
    // Wait for ancestor double-tap gesture arena timeout (300ms) + 180ms fade pop
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();
    expect(find.byType(LiveRoomScreen), findsNothing);
    expect(find.byType(ChatThreadScreen), findsOneWidget);
  });

  testWidgets(
      'ChatThreadScreen header avatar opens ProfileViewScreen when user is not live',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        const ChatThreadScreen(
          otherAuthId: 'mock_maya',
          otherDisplayName: 'Maya',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final profileHeaderAvatar = find.descendant(
      of: find.byType(ChatThreadScreen),
      matching: find.byWidgetPredicate(
        (w) => w is GestureDetector && w.child is Stack,
      ),
    ).first;
    await tester.tap(profileHeaderAvatar);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(ProfileViewScreen), findsOneWidget);
    expect(
      tester.widget<ProfileViewScreen>(find.byType(ProfileViewScreen)).authId,
      'mock_maya',
    );
  });

  testWidgets(
      'Rapid double-tap on ChatThreadScreen live avatar and system back pop once cleanly to ChatThreadScreen',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        const ChatThreadScreen(
          otherAuthId: 'creator_nicole',
          otherDisplayName: 'Nicole',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final liveHeaderAvatar = find.descendant(
      of: find.byType(ChatThreadScreen),
      matching: find.byWidgetPredicate(
        (w) => w is GestureDetector && w.child is Stack,
      ),
    ).first;

    // Rapidly invoke two taps before transition settles
    await tester.tap(liveHeaderAvatar);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(liveHeaderAvatar, warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(LiveRoomScreen), findsOneWidget);

    // Trigger system back (PopScope -> _handleBack -> _leave -> fastExitOnBack onBack)
    await Navigator.of(tester.element(find.byType(LiveRoomScreen))).maybePop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();

    expect(find.byType(LiveRoomScreen), findsNothing);
    expect(find.byType(ChatThreadScreen), findsOneWidget);
  });
}
