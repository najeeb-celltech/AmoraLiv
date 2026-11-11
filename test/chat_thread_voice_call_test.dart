import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/chat/data/chat_repository.dart';
import 'package:amoraliv/features/chat/presentation/chat_providers.dart';
import 'package:amoraliv/features/chat/presentation/chat_thread_screen.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/wallet/data/wallet_repository.dart';
import 'package:amoraliv/features/wallet/presentation/wallet_screen.dart';
import 'package:amoraliv/features/live/data/live_repository.dart';

class _MockProfileRepo extends Fake implements ProfileRepository {
  @override
  models.Document? peekMine() => null;
  @override
  Future<models.Document?> loadMyProfile({bool force = false}) async => null;
  @override
  Future<models.Document?> profileFor(String authId) async => null;
  @override
  Future<String?> profileDocIdFor(String authId) async => null;
  @override
  Future<({DateTime? lastActiveAt, String? presenceStatus})> presenceFor(
    String authId,
  ) async =>
      (lastActiveAt: null, presenceStatus: 'online');
}

class _MockSocialRepo extends Fake implements SocialRepository {
  @override
  String avatarUrl(String? fileId) => '';
}

class _MockWalletRepo extends Fake implements WalletRepository {
  @override
  Future<void> warmCheckout() async {}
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

class _MockLiveRepo extends Fake implements LiveRepository {
  @override
  Future<List<LiveGift>> catalog() async => [];
}

class _MockChatRepo extends Fake implements ChatRepository {
  final List<ChatMessage> _msgs = [];

  @override
  Future<ChatThread> openThreadWith(
    String otherAuthId, {
    String? displayName,
    String? avatarUrl,
    String? assetAvatar,
    bool? isOnline,
  }) async => ChatThread(
        id: 'mock_th_test',
        boyId: 'my_auth_id',
        girlId: otherAuthId,
        otherAuthId: otherAuthId,
        unread: 0,
      );

  @override
  Future<List<ChatMessage>> loadMessages(String threadId, {int limit = 50}) async =>
      List.from(_msgs);

  @override
  Future<ChatMessage> sendMessage({
    required ChatThread thread,
    required String text,
    String? mediaFileId,
  }) async {
    final msg = ChatMessage(
      id: 'mock_msg_${DateTime.now().microsecondsSinceEpoch}',
      threadId: thread.id,
      senderId: 'my_auth_id',
      receiverId: thread.otherAuthId,
      text: text,
      mediaFileId: mediaFileId,
      createdAt: DateTime.now(),
      chargeStatus: 'free',
    );
    _msgs.add(msg);
    return msg;
  }

  @override
  Future<ChatMessage> sendPhotoMessage({
    required ChatThread thread,
    required String filePath,
  }) async {
    return sendMessage(
      thread: thread,
      text: '[Photo] $filePath',
      mediaFileId: filePath,
    );
  }
}

void main() {
  setUpAll(() {
    if (sl.isRegistered<ProfileRepository>()) {
      sl.unregister<ProfileRepository>();
    }
    sl.registerSingleton<ProfileRepository>(_MockProfileRepo());

    if (sl.isRegistered<SocialRepository>()) {
      sl.unregister<SocialRepository>();
    }
    sl.registerSingleton<SocialRepository>(_MockSocialRepo());

    if (sl.isRegistered<WalletRepository>()) {
      sl.unregister<WalletRepository>();
    }
    sl.registerSingleton<WalletRepository>(_MockWalletRepo());

    if (sl.isRegistered<LiveRepository>()) {
      sl.unregister<LiveRepository>();
    }
    sl.registerSingleton<LiveRepository>(_MockLiveRepo());
  });

  testWidgets(
      'Call icon opens Premium Match Call modal and navigates to Wallet',
      (tester) async {
    final mockChat = _MockChatRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatRepositoryProvider.overrideWithValue(mockChat),
        ],
        child: const MaterialApp(
          home: ChatThreadScreen(
            otherAuthId: 'mock_amora',
            otherDisplayName: 'Amora Official',
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify call icon exists in header
    final callIconFinder = find.byTooltip('Call');
    expect(callIconFinder, findsOneWidget);

    // Tap the call icon
    await tester.tap(callIconFinder);
    await tester.pumpAndSettle();

    // Verify "Premium Match Call" and "300/min" modal is displayed
    expect(find.text('Premium Match Call'), findsOneWidget);
    expect(find.text('300/min'), findsOneWidget);

    // Tap the Premium Match Call row
    await tester.tap(find.text('Premium Match Call'));
    await tester.pumpAndSettle();

    // Verify it navigated to WalletScreen (Coins page)
    expect(find.byType(WalletScreen), findsOneWidget);
  });

  testWidgets('Voice mic: hold to record and release to send', (tester) async {
    final mockChat = _MockChatRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatRepositoryProvider.overrideWithValue(mockChat),
        ],
        child: const MaterialApp(
          home: ChatThreadScreen(
            otherAuthId: 'mock_amora',
            otherDisplayName: 'Amora Official',
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final micFinder = find.byKey(const ValueKey('voice_mic_listener'));
    expect(micFinder, findsOneWidget);

    // Press down and hold mic
    final gesture = await tester.startGesture(tester.getCenter(micFinder));
    await tester.pump(const Duration(milliseconds: 200));

    // Live timer & slide to cancel should be visible
    expect(find.text('0:00'), findsOneWidget);
    expect(find.text('Slide to cancel'), findsOneWidget);

    // Hold for 1 second
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0:01'), findsOneWidget);

    // Release to send
    await gesture.up();
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();

    // Voice note bubble should now be in the thread!
    expect(find.text('Voice note'), findsOneWidget);
  });

  testWidgets('Voice mic: slide left past 60px and release cancels recording',
      (tester) async {
    final mockChat = _MockChatRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          chatRepositoryProvider.overrideWithValue(mockChat),
        ],
        child: const MaterialApp(
          home: ChatThreadScreen(
            otherAuthId: 'mock_amora',
            otherDisplayName: 'Amora Official',
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final micFinder = find.byKey(const ValueKey('voice_mic_listener'));
    expect(micFinder, findsOneWidget);

    final gesture = await tester.startGesture(tester.getCenter(micFinder));
    await tester.pump(const Duration(milliseconds: 200));

    // Slide left by 80 pixels
    await gesture.moveBy(const Offset(-80, 0));
    await tester.pump();

    // Should indicate "Release to cancel"
    expect(find.text('Release to cancel'), findsOneWidget);

    // Release finger while in cancel zone
    await gesture.up();
    await tester.pump();

    // SnackBar "Recording cancelled" is shown
    expect(find.text('Recording cancelled'), findsOneWidget);
  });
}
