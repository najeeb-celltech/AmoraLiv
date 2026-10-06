import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/profile/presentation/amora_cards_screen.dart';
import 'package:amoraliv/features/profile/presentation/my_profile_screen.dart';
import 'package:amoraliv/features/profile/presentation/tango_cards_screen.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/social/presentation/social_providers.dart';

class _MockSocialRepo extends Fake implements SocialRepository {
  @override
  String avatarUrl(String? fileId) => '';

  @override
  Future<({int followers, int following, int posts})> loadUserStats(
    String authId,
  ) async =>
      (followers: 128, following: 42, posts: 0);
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
      'MyProfileScreen initial default view does NOT show posts/moments, and swipe up smoothly reveals them',
      (tester) async {
    final mockSocial = _MockSocialRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socialRepositoryProvider.overrideWithValue(mockSocial),
        ],
        child: MaterialApp(
          home: MyProfileScreen(profile: dummyProfile),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 400));

    // 1. Initial / Default view:
    // User details and stats are visible
    expect(find.text('Sophia Loren'), findsOneWidget);
    expect(find.text('@sophia_loren'), findsOneWidget);
    expect(find.text('Traveler & content creator ✨'), findsOneWidget);
    expect(find.text('Earned'), findsOneWidget);
    expect(find.text('Followers'), findsOneWidget);
    expect(find.text('Following'), findsOneWidget);

    // Swipe up badge is removed per user request
    expect(find.text('Swipe up for Posts & Moments'), findsNothing);

    // Fixed floating bottom action buttons are present
    expect(find.text('Create Post'), findsOneWidget);
    expect(find.byIcon(LucideIcons.video), findsOneWidget);

    // Only ONE pencil icon on screen (the round edit button next to stats), none on top bar
    expect(find.byIcon(LucideIcons.pencil), findsOneWidget);

    // Posts and moments content should NOT be displayed in the default view
    expect(find.text('No Posts Yet'), findsNothing);
    expect(find.text('No Moments Yet'), findsNothing);

    // 2. Swipe up (drag upwards):
    await tester.drag(find.text('Sophia Loren'), const Offset(0, -600));
    await tester.pump(const Duration(milliseconds: 600));

    // Now Section 2 (Posts & Moments) is active!
    expect(find.text('Posts 0'), findsOneWidget);
    expect(find.text('Moments 0'), findsOneWidget);

    // In Section 2 top bar, no pencil edit icon either
    expect(find.byIcon(LucideIcons.pencil), findsNothing);

    // Well-aligned empty state "No Posts Yet" is visible with friendly subtitle
    expect(find.text('No Posts Yet'), findsOneWidget);
    expect(
      find.text('Photos and videos you create will appear here.'),
      findsOneWidget,
    );

    // Fixed floating action buttons still remain anchored
    expect(find.text('Create Post'), findsOneWidget);

    // 3. Switch to Moments tab
    await tester.tap(find.byType(Tab).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('No Moments Yet'), findsOneWidget);
    expect(
      find.text('Moments and daily stories will appear here.'),
      findsOneWidget,
    );

    // 4. Tap the down arrow button to smoothly slide back to profile overview
    final backToProfileFinder = find.byTooltip('Back to profile');
    expect(backToProfileFinder, findsOneWidget);
    await tester.tap(backToProfileFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Now Section 1 is back in view!
    expect(find.text('Sophia Loren'), findsOneWidget);
    expect(find.text('Swipe up for Posts & Moments'), findsNothing);
    expect(find.text('No Posts Yet'), findsNothing);
  });

  testWidgets('Tapping the bottom video icon pushes GoLivePreparationScreen',
      (tester) async {
    final mockSocial = _MockSocialRepo();
    Route<dynamic>? pushedRoute;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socialRepositoryProvider.overrideWithValue(mockSocial),
        ],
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

  testWidgets(
      'Tapping top 3-dot icon opens modal sheet with Amora Cards and Gifts Collection',
      (tester) async {
    final mockSocial = _MockSocialRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socialRepositoryProvider.overrideWithValue(mockSocial),
        ],
        child: MaterialApp(
          home: MyProfileScreen(profile: dummyProfile),
        ),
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
    final backArrowFinder = find.byIcon(Icons.arrow_back);
    expect(backArrowFinder, findsOneWidget);
    await tester.tap(backArrowFinder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Back to profile screen
    expect(find.byType(MyProfileScreen), findsOneWidget);
  });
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
