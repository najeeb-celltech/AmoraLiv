import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/social/presentation/profile_view_screen.dart';
import 'package:amoraliv/features/social/presentation/social_providers.dart';

class _MockSocialRepository extends Fake implements SocialRepository {
  final Set<String> _followed = <String>{};

  @override
  bool isLocallyFollowed(String followeeId) => _followed.contains(followeeId);

  @override
  bool isLocallyUnfollowed(String followeeId) => !_followed.contains(followeeId);

  @override
  Future<bool> isFollowing(String followeeId) async => _followed.contains(followeeId);

  @override
  Future<void> follow(String followeeId) async {
    _followed.add(followeeId);
  }

  @override
  Future<void> unfollow(String followeeId) async {
    _followed.remove(followeeId);
  }

  @override
  String avatarUrl(String? fileId) => '';

  @override
  Future<models.Document?> loadUserProfile(String authId) async {
    return models.Document(
      $id: authId,
      $collectionId: 'users',
      $databaseId: 'default',
      $createdAt: '2026-01-01',
      $updatedAt: '2026-01-01',
      $permissions: [],
      data: {
        'authId': authId,
        'displayName': 'Creator Star',
        'avatarFileId': '',
      },
    );
  }

  @override
  Future<List<FeedPost>> loadUserPosts(String authId, {int limit = 18, String? cursor, String? fallbackName}) async => [];

  @override
  Future<({int followers, int following, int posts})> loadUserStats(String authId) async {
    return (followers: _followed.contains(authId) ? 100 : 99, following: 20, posts: 5);
  }

  @override
  Future<String> myRole() async => 'user';

  @override
  Future<String> myAuthId() async => 'my_auth_id';

  @override
  Future<StoryRing?> fetchAuthorStories(String authorId, {String? authorName, String? authorAvatarFileId}) async => null;
}

void main() {
  setUpAll(() {
    if (sl.isRegistered<SocialRepository>()) {
      sl.unregister<SocialRepository>();
    }
    sl.registerSingleton<SocialRepository>(_MockSocialRepository());
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Following in live room reflects as Following in creator profile', (tester) async {
    final mockRepo = _MockSocialRepository();
    final container = ProviderContainer(
      overrides: [
        socialRepositoryProvider.overrideWithValue(mockRepo),
      ],
    );

    const hostId = 'host_creator_123';
    const hostName = 'Amora Creator';

    // Simulate user clicking '+' (follow) in live stream
    container.read(followingMapProvider.notifier).setFollowing(hostId, true);
    expect(container.read(followingMapProvider)[hostId], isTrue);

    // User clicks creator profile badge to open creator profile
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: ProfileViewScreen(
            authId: hostId,
            displayName: hostName,
            initialFollowing: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify creator's profile displays "Unfollow" button
    expect(find.widgetWithText(InkWell, 'Unfollow'), findsOneWidget);
    expect(find.byIcon(LucideIcons.userMinus), findsOneWidget);

    // Now, if user clicks "Unfollow" on the profile page to unfollow
    await tester.tap(find.widgetWithText(InkWell, 'Unfollow'));
    await tester.pumpAndSettle();

    // Verify it changed to "Follow"
    expect(find.widgetWithText(InkWell, 'Follow'), findsOneWidget);
    expect(container.read(followingMapProvider)[hostId], isFalse);

    // And if user taps "Follow" again
    await tester.tap(find.widgetWithText(InkWell, 'Follow'));
    await tester.pumpAndSettle();

    // Verify it changed back to "Unfollow"
    expect(find.widgetWithText(InkWell, 'Unfollow'), findsOneWidget);
    expect(container.read(followingMapProvider)[hostId], isTrue);
  });

  testWidgets('Unfollowed creator opens with Follow and clicking it syncs to Following', (tester) async {
    final mockRepo = _MockSocialRepository();
    final container = ProviderContainer(
      overrides: [
        socialRepositoryProvider.overrideWithValue(mockRepo),
      ],
    );

    const hostId = 'unfollowed_creator_456';
    const hostName = 'New Host';

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: ProfileViewScreen(
            authId: hostId,
            displayName: hostName,
            initialFollowing: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify profile initially displays "Follow"
    expect(find.widgetWithText(InkWell, 'Follow'), findsOneWidget);

    // User taps "Follow"
    await tester.tap(find.widgetWithText(InkWell, 'Follow'));
    await tester.pumpAndSettle();

    // State is synchronized to "Unfollow"
    expect(find.widgetWithText(InkWell, 'Unfollow'), findsOneWidget);
    expect(container.read(followingMapProvider)[hostId], isTrue);
  });

  testWidgets('FollowingMapNotifier toggle and check correctly sync state with repo', (tester) async {
    final mockRepo = _MockSocialRepository();
    final container = ProviderContainer(
      overrides: [
        socialRepositoryProvider.overrideWithValue(mockRepo),
      ],
    );

    final notifier = container.read(followingMapProvider.notifier);
    const testUser = 'user_sync_test_999';

    // Initial check: not followed
    final initialCheck = await notifier.check(testUser);
    expect(initialCheck, isFalse);
    expect(container.read(followingMapProvider)[testUser], isFalse);

    // Toggle: now followed
    final afterToggle = await notifier.toggle(testUser);
    expect(afterToggle, isTrue);
    expect(container.read(followingMapProvider)[testUser], isTrue);
    expect(mockRepo.isLocallyFollowed(testUser), isTrue);

    // Toggle again: now unfollowed
    final afterSecondToggle = await notifier.toggle(testUser);
    expect(afterSecondToggle, isFalse);
    expect(container.read(followingMapProvider)[testUser], isFalse);
    expect(mockRepo.isLocallyFollowed(testUser), isFalse);
  });
}
