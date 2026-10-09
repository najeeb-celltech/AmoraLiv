import 'package:appwrite/models.dart' as models;
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/live/presentation/become_a_fan_sheet.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/social/presentation/profile_view_screen.dart';
import 'package:amoraliv/features/social/presentation/social_providers.dart';

class _MockSocialRepo extends Fake implements SocialRepository {
  @override
  String avatarUrl(String? fileId) => '';

  @override
  String postImageUrl(String fileId, {bool preview = true}) => fileId;

  @override
  Future<({int followers, int following, int posts})> loadUserStats(
    String authId,
  ) async =>
      (followers: 120, following: 45, posts: 10);

  @override
  Future<models.Document?> loadUserProfile(String authId) async => null;

  @override
  Future<List<FeedPost>> loadUserPosts(
    String authId, {
    int limit = 12,
    String? cursor,
    String? fallbackName,
  }) async =>
      [];

  @override
  Future<String> myRole() async => 'user';

  @override
  Future<String> myAuthId() async => 'my_test_auth_id';
}

void main() {
  setUpAll(() {
    if (sl.isRegistered<SocialRepository>()) {
      sl.unregister<SocialRepository>();
    }
    sl.registerSingleton<SocialRepository>(_MockSocialRepo());
  });

  testWidgets(
      'ProfileViewScreen shows modern user profile UI with ambient header, name, verified, stats, and action buttons',
      (tester) async {
    final mockSocial = _MockSocialRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socialRepositoryProvider.overrideWithValue(mockSocial),
        ],
        child: const MaterialApp(
          home: ProfileViewScreen(
            authId: 'commenter_123',
            displayName: 'Sophie',
            initialFollowing: false,
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Verify Display Name and Handle
    expect(find.text('Sophie'), findsWidgets);
    expect(find.text('@sophie'), findsOneWidget);

    // Verify Verified badge
    expect(find.byIcon(Icons.verified), findsOneWidget);

    // Verify Stats
    expect(find.text('Followers'), findsOneWidget);
    expect(find.text('Following'), findsOneWidget);
    expect(find.text('Posts'), findsOneWidget);
    expect(find.text('Fans'), findsOneWidget);

    // Verify Follow Button, Message Button, Gift Button
    expect(find.text('Follow'), findsOneWidget);
    expect(find.byIcon(LucideIcons.messageCircle), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.gift_fill), findsOneWidget);
    // When unfollowed, the fan icon button is hidden
    expect(find.byIcon(Icons.favorite_rounded), findsNothing);

    // Tap Follow button and verify it changes to Unfollow button
    await tester.tap(find.text('Follow'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Unfollow'), findsOneWidget);
    // When followed, the fan icon button smoothly appears
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

    // Verify unfollow button Container has no border
    final unfollowFinder = find.ancestor(
      of: find.text('Unfollow'),
      matching: find.byType(Container),
    );
    expect(unfollowFinder, findsWidgets);
    final unfollowContainer = tester.widget<Container>(unfollowFinder.first);
    final unfollowBoxDecoration = unfollowContainer.decoration as BoxDecoration?;
    expect(unfollowBoxDecoration?.border, isNull);

    // Test gift sheet opens on gift icon tap
    await tester.tap(find.byIcon(CupertinoIcons.gift_fill));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Send a Gift'), findsOneWidget);
    expect(find.text('To Sophie'), findsOneWidget);
    expect(find.text('Star'), findsOneWidget);

    // Send a gift and close
    await tester.tap(find.text('Star'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('🎉 Sent Star to Sophie!'), findsOneWidget);

    // Test Become a Fan sheet opens on fan favorite icon tap
    await tester.tap(find.byIcon(Icons.favorite_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(BecomeAFanSheet), findsOneWidget);

    // Close Become a Fan sheet
    Navigator.of(tester.element(find.byType(BecomeAFanSheet))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Tap Unfollow button and verify it changes back to Follow
    await tester.tap(find.text('Unfollow'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Follow'), findsOneWidget);
    // When unfollowed, the fan button is hidden again
    expect(find.byIcon(Icons.favorite_rounded), findsNothing);

    // Open top three dot menu
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify creator menu items are displayed
    expect(find.text('Make Admin'), findsOneWidget);
    expect(find.text('Block'), findsOneWidget);
    expect(find.text('Mute'), findsOneWidget);
    expect(find.text('Kick Out'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);

    // Close bottom sheet
    await tester.tap(find.text('Mute'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify Section 2 Tabs: All, Videos, Exclusive exactly like creators profile sheet
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Videos'), findsOneWidget);
    expect(find.text('Exclusive'), findsOneWidget);

    expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
    expect(find.byIcon(Icons.play_circle_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.star_outline_rounded), findsOneWidget);

    // Tap Videos tab
    await tester.tap(find.text('Videos'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Tap Exclusive tab
    await tester.tap(find.text('Exclusive'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Tap All tab
    await tester.tap(find.text('All'), warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  });
}
