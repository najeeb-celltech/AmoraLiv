import 'package:appwrite/models.dart' as models;
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/profile/presentation/amora_cards_screen.dart';
import 'package:amoraliv/features/profile/presentation/my_profile_screen.dart';
import 'package:amoraliv/features/profile/presentation/profile_post_viewer_screen.dart';
import 'package:amoraliv/features/profile/presentation/tango_cards_screen.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/social/presentation/social_providers.dart';

class _MockSocialRepo extends Fake implements SocialRepository {
  @override
  String avatarUrl(String? fileId) => '';

  @override
  String postImageUrl(String fileId, {bool preview = true}) => fileId;

  @override
  Future<({int followers, int following, int posts})> loadUserStats(
    String authId,
  ) async => (followers: 128, following: 42, posts: 0);
}

void main() {
  final dummyProfile = models.Document(
    $id: 'profile_test_1',
    $collectionId: 'profiles',
    $databaseId: 'default',
    $createdAt: '2026-01-01',
    $updatedAt: '2026-01-01',
    $permissions: [],
    data: {
      'authId': 'user_test_1',
      'displayName': 'Sophia Loren',
      'username': 'sophia_loren',
      'bio': 'Traveler & content creator ✨',
      'avatarFileId': '',
    },
  );

  setUpAll(() {
    if (sl.isRegistered<SocialRepository>()) {
      sl.unregister<SocialRepository>();
    }
    sl.registerSingleton<SocialRepository>(_MockSocialRepo());
  });

  testWidgets(
    'MyProfileScreen shows both profile details and posts/moments immediately on open',
    (tester) async {
      final mockSocial = _MockSocialRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [socialRepositoryProvider.overrideWithValue(mockSocial)],
          child: MaterialApp(home: MyProfileScreen(profile: dummyProfile)),
        ),
      );

      await tester.pump(const Duration(milliseconds: 400));

      // 1. Initial view:
      // User details and stats are visible
      expect(find.text('Sophia Loren'), findsOneWidget);
      expect(find.text('@sophia_loren'), findsOneWidget);
      expect(find.text('Traveler & content creator ✨'), findsOneWidget);
      expect(find.text('Earned'), findsOneWidget);
      expect(find.text('Followers'), findsOneWidget);
      expect(find.text('Following'), findsOneWidget);

      // Bottom action buttons are present directly below stats
      expect(find.text('Add Post'), findsOneWidget);
      expect(find.byIcon(LucideIcons.video), findsOneWidget);
      expect(find.byIcon(LucideIcons.wallet), findsOneWidget);

      // Only ONE pencil icon on screen (the round edit button in top nav)
      expect(find.byIcon(LucideIcons.pencil), findsOneWidget);

      // Posts and moments section IS directly visible when user opens the screen
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Exclusive'), findsOneWidget);
      expect(find.byType(CustomScrollView), findsOneWidget);
      expect(find.byType(SliverGrid), findsOneWidget);

      // 2. Switch to Exclusive tab
      await tester.tap(find.byType(Tab).last);
      await tester.pumpAndSettle();

      expect(find.text('No Exclusive Yet'), findsOneWidget);
      expect(
        find.text('Exclusive content and posts will appear here.'),
        findsOneWidget,
      );

      // 3. User can scroll smoothly
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(find.text('Exclusive'), findsOneWidget);

      await tester.drag(find.byType(CustomScrollView), const Offset(0, 300));
      await tester.pumpAndSettle();

      expect(find.text('Sophia Loren'), findsOneWidget);
      expect(find.text('Add Post'), findsOneWidget);
    },
  );

  testWidgets('Tapping the bottom video icon pushes GoLivePreparationScreen', (
    tester,
  ) async {
    final mockSocial = _MockSocialRepo();
    Route<dynamic>? pushedRoute;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [socialRepositoryProvider.overrideWithValue(mockSocial)],
        child: MaterialApp(
          home: MyProfileScreen(profile: dummyProfile),
          onGenerateRoute: (settings) {
            return MaterialPageRoute(
              settings: settings,
              builder: (ctx) => const SizedBox(),
            );
          },
          navigatorObservers: [
            _TestNavObserver((route) => pushedRoute = route),
          ],
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 300));

    final videoBtnFinder = find.byIcon(LucideIcons.video);
    expect(videoBtnFinder, findsOneWidget);

    await tester.tap(videoBtnFinder);
    await tester.pump();

    expect(pushedRoute, isNotNull);
    expect(pushedRoute, isA<MaterialPageRoute>());
    final materialRoute = pushedRoute as MaterialPageRoute;
    final builtWidget = materialRoute.builder(tester.element(videoBtnFinder));
    expect(builtWidget.runtimeType.toString(), 'GoLivePreparationScreen');

    // Flush pending 4-second timer inside GoLivePreparationScreen.initState
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Tapping bottom withdrawal icon pushes GetMoneyScreen', (
    tester,
  ) async {
    final mockSocial = _MockSocialRepo();
    Route<dynamic>? pushedRoute;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [socialRepositoryProvider.overrideWithValue(mockSocial)],
        child: MaterialApp(
          home: MyProfileScreen(profile: dummyProfile),
          onGenerateRoute: (settings) {
            return MaterialPageRoute(
              settings: settings,
              builder: (ctx) => const SizedBox(),
            );
          },
          navigatorObservers: [
            _TestNavObserver((route) => pushedRoute = route),
          ],
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 300));

    final walletBtnFinder = find.byIcon(LucideIcons.wallet);
    expect(walletBtnFinder, findsOneWidget);

    await tester.tap(walletBtnFinder);
    await tester.pump();

    expect(pushedRoute, isNotNull);
    final materialRoute = pushedRoute as MaterialPageRoute;
    final builtWidget = materialRoute.builder(tester.element(walletBtnFinder));
    expect(builtWidget.runtimeType.toString(), 'GetMoneyScreen');
  });

  testWidgets(
    'Tapping top 3-dot icon opens modal sheet with Amora Cards and Gifts Collection',
    (tester) async {
      final mockSocial = _MockSocialRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [socialRepositoryProvider.overrideWithValue(mockSocial)],
          child: MaterialApp(home: MyProfileScreen(profile: dummyProfile)),
        ),
      );

      await tester.pump(const Duration(milliseconds: 300));

      // Tap top 3-dot icon
      final moreBtnFinder = find.byIcon(Icons.more_vert).first;
      expect(moreBtnFinder, findsOneWidget);
      await tester.tap(moreBtnFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Modal bottom sheet is opened with both options
      expect(find.text('Amora Cards'), findsOneWidget);
      expect(find.text('Gifts Collection'), findsOneWidget);

      // Tap Amora Cards
      await tester.tap(find.text('Amora Cards'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // AmoraCardsScreen is displayed with heading 'Amora Cards'
      expect(find.byType(AmoraCardsScreen), findsOneWidget);
      expect(find.text('Amora Cards'), findsOneWidget);
      expect(find.text('My Cards'), findsOneWidget);
      expect(find.text('Owned cards'), findsOneWidget);
      expect(find.text('No cards collected yet'), findsOneWidget);

      // Switch to Owned cards tab
      await tester.tap(find.text('Owned cards'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('No cards collected yet'), findsOneWidget);

      // Tap back button
      final backArrowFinder = find.byIcon(Icons.arrow_back_ios_new_rounded);
      expect(backArrowFinder, findsOneWidget);
      await tester.tap(backArrowFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Back to profile screen
      expect(find.byType(MyProfileScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Tapping a post opens ProfilePostViewerScreen full-screen viewer matching reference',
    (tester) async {
      final mockSocial = _MockSocialRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [socialRepositoryProvider.overrideWithValue(mockSocial)],
          child: MaterialApp(home: MyProfileScreen(profile: dummyProfile)),
        ),
      );

      await tester.pump(const Duration(milliseconds: 300));

      final gridFinder = find.byType(SliverGrid);
      expect(gridFinder, findsOneWidget);

      // Scroll up so post tiles are visible within test viewport
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -250));
      await tester.pumpAndSettle();

      // Tap the first post in the SliverGrid
      await tester.tap(
        find
            .descendant(of: gridFinder, matching: find.byType(GestureDetector))
            .first,
      );
      await tester.pumpAndSettle();

      // Verify ProfilePostViewerScreen is displayed with all elements matching reference
      expect(find.byType(ProfilePostViewerScreen), findsOneWidget);
      expect(find.text('Follow'), findsOneWidget);
      expect(find.byIcon(LucideIcons.share2), findsWidgets);
      expect(find.byIcon(CupertinoIcons.gift_fill), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);

      // Tap back button
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      // Returned to MyProfileScreen
      expect(find.byType(MyProfileScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Tapping Add Post opens Choose Post Type dialog and advances to Select Media Source',
    (tester) async {
      final mockSocial = _MockSocialRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [socialRepositoryProvider.overrideWithValue(mockSocial)],
          child: MaterialApp(home: MyProfileScreen(profile: dummyProfile)),
        ),
      );

      await tester.pump(const Duration(milliseconds: 300));

      // Tap Add Post button
      final addPostBtn = find.text('Add Post');
      expect(addPostBtn, findsOneWidget);
      await tester.tap(addPostBtn);
      await tester.pumpAndSettle();

      // Step 1: Choose Post Type
      expect(find.text('Choose Post Type'), findsOneWidget);
      expect(
        find.text('Select the type of post you want to\ncreate'),
        findsOneWidget,
      );
      expect(find.text('Regular'), findsOneWidget);
      expect(find.text('Visible to all'), findsOneWidget);
      expect(find.text('Exclusive'), findsWidgets);
      expect(find.text('For subscribers'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      // Tap Regular
      await tester.tap(find.text('Regular'));
      await tester.pumpAndSettle();

      // Step 2: Select Media Source
      expect(find.text('Select Media Source'), findsOneWidget);
      expect(
        find.text('Choose how you want to add your\nmedia'),
        findsOneWidget,
      );
      expect(find.text('Gallery'), findsOneWidget);
      expect(find.text('Camera'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      // Tap Cancel
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Dialog dismissed
      expect(find.text('Select Media Source'), findsNothing);
    },
  );
}

class _TestNavObserver extends NavigatorObserver {
  final void Function(Route<dynamic> route) onPushed;
  _TestNavObserver(this.onPushed);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (previousRoute != null) {
      onPushed(route);
    }
  }
}
