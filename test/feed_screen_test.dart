import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/social/presentation/feed_screen.dart';
import 'package:amoraliv/features/social/presentation/social_providers.dart';
import 'package:amoraliv/features/wallet/data/wallet_repository.dart';
import 'package:flutter/services.dart';
import 'package:amoraliv/features/wallet/presentation/wallet_providers.dart';
import 'package:amoraliv/features/wallet/presentation/wallet_screen.dart';

class _FakeProfileRepository extends Fake implements ProfileRepository {
  final models.Document dummyDoc = models.Document(
    $id: 'user123',
    $collectionId: 'profiles',
    $databaseId: 'default',
    $createdAt: '2026-01-01',
    $updatedAt: '2026-01-01',
    $permissions: [],
    data: {
      'authId': 'user123',
      'displayName': 'Alex Rivera',
      'avatarFileId': 'avatar123',
    },
  );

  @override
  models.Document? peekMine() => dummyDoc;

  @override
  Future<models.Document?> loadMyProfile({bool force = false}) async => dummyDoc;
}

class _FakeWalletRepository extends Fake implements WalletRepository {
  @override
  Future<void> warmCheckout() async {}

  @override
  Future<List<CoinPackage>> listPackages({bool force = false}) async => [];

  @override
  Future<WalletState> loadWallet({bool force = false}) async => WalletState(
        coinBalance: 1200,
        earningsCoins: 500,
        lifetimeSpent: 300,
        lifetimeEarned: 800,
      );
}

class _FakeSocialRepository extends Fake implements SocialRepository {
  final _samplePosts = [
    FeedPost(
      id: 'post_1',
      authorId: 'author_1',
      authorName: 'Alice',
      authorAvatarFileId: 'avatar_1',
      imageFileId: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb',
      caption: 'Sunset vibes',
      likeCount: 42,
      commentCount: 5,
      liked: false,
      createdAt: '2026-09-20T10:00:00Z',
    ),
    FeedPost(
      id: 'post_2',
      authorId: 'author_2',
      authorName: 'Bob',
      authorAvatarFileId: 'avatar_2',
      imageFileId: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d',
      caption: 'Coffee time',
      likeCount: 88,
      commentCount: 12,
      liked: true,
      createdAt: '2026-09-20T11:00:00Z',
    ),
  ];

  @override
  FeedSnapshot? peekFeed(String scope) => FeedSnapshot(
        scope: scope,
        posts: _samplePosts,
        stories: [],
        nextCursor: null,
        fetchedAt: DateTime.now(),
      );

  @override
  Future<FeedSnapshot> fetchHome({
    String scope = 'explore',
    int limit = 8,
    bool force = false,
  }) async =>
      FeedSnapshot(
        scope: scope,
        posts: _samplePosts,
        stories: [],
        nextCursor: null,
        fetchedAt: DateTime.now(),
      );

  @override
  String avatarUrl(String? fileId) => 'https://example.com/avatar/$fileId';

  @override
  String postImageUrl(String fileId, {bool preview = true}) =>
      fileId.startsWith('http') ? fileId : 'https://example.com/post/$fileId';

  @override
  RealtimeSubscription subscribePosts() => throw UnimplementedError();
}

void main() {
  setUpAll(() {
    if (sl.isRegistered<ProfileRepository>()) {
      sl.unregister<ProfileRepository>();
    }
    sl.registerSingleton<ProfileRepository>(_FakeProfileRepository());

    if (sl.isRegistered<SocialRepository>()) {
      sl.unregister<SocialRepository>();
    }
    sl.registerSingleton<SocialRepository>(_FakeSocialRepository());
  });

  testWidgets('FeedScreen renders redesigned header with coin pill and 2-column grid cards', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(400, 900));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    final fakeSocial = _FakeSocialRepository();
    final fakeWallet = _FakeWalletRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socialRepositoryProvider.overrideWithValue(fakeSocial),
          walletRepositoryProvider.overrideWithValue(fakeWallet),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: FeedScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // 1. Header: Coin Balance Pill [🟡 1200 +]
    expect(find.text('1200'), findsOneWidget);
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);

    // 2. Feed cards: Verify viewer count icon (eye) and diamond icon
    expect(find.byIcon(Icons.remove_red_eye_outlined), findsNWidgets(2));
    expect(find.byIcon(Icons.diamond_outlined), findsNWidgets(2));

    // 3. Verify creator names on the cards
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Bob'), findsOneWidget);
  });

  testWidgets('Tapping the plus icon on homepage header navigates to coins page', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('razorpay_flutter'),
      (MethodCall methodCall) async => null,
    );

    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(400, 900));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    final fakeSocial = _FakeSocialRepository();
    final fakeWallet = _FakeWalletRepository();
    final container = ProviderContainer(
      overrides: [
        socialRepositoryProvider.overrideWithValue(fakeSocial),
        walletRepositoryProvider.overrideWithValue(fakeWallet),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: FeedScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify initial homeTabIndexProvider is 0
    expect(container.read(homeTabIndexProvider), 0);

    // Tap the plus icon on top of the homepage feed
    await tester.tap(find.byKey(const Key('feed_coin_plus_button')));
    await tester.pumpAndSettle();

    // Verify homeTabIndexProvider is updated to 3 (Coins page)
    expect(container.read(homeTabIndexProvider), 3);

    // Verify WalletScreen / Coins page is open and displayed
    expect(find.byType(WalletScreen), findsOneWidget);
    expect(find.text('Best Offers'), findsOneWidget);
  });
}
