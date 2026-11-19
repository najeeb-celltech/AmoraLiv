import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:amoraliv/features/live/data/live_repository.dart';
import 'package:amoraliv/features/live/presentation/live_creator_profile_sheet.dart';
import 'package:amoraliv/features/profile/presentation/profile_post_viewer_screen.dart';
import 'package:amoraliv/features/social/presentation/profile_view_screen.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/social/presentation/social_providers.dart';
import 'package:appwrite/models.dart' as models;

class _MockSocialRepo extends Fake implements SocialRepository {
  final Map<String, bool> _follows = {};
  @override
  bool isLocallyFollowed(String id) => _follows[id] ?? false;
  @override
  bool isLocallyUnfollowed(String id) => !(_follows[id] ?? false);
  @override
  Future<bool> isFollowing(String id) async => _follows[id] ?? false;
  @override
  Future<void> follow(String id) async => _follows[id] = true;
  @override
  Future<void> unfollow(String id) async => _follows[id] = false;
  @override
  Future<List<PostComment>> fetchComments(String postId, {int limit = 50}) async => [];
  @override
  Future<({PostComment comment, int likeCount, int commentCount})> addComment(
      String postId, String text) async {
    return (
      comment: PostComment(
        id: 'mock_comment',
        postId: postId,
        userId: 'u',
        authorName: 'You',
        text: text,
        createdAt: DateTime.now().toIso8601String(),
      ),
      likeCount: 50,
      commentCount: 3,
    );
  }
  @override
  Future<models.Document?> loadUserProfile(String authId) async => null;
  @override
  Future<List<FeedPost>> loadUserPosts(
    String authId, {
    int limit = 6,
    String? cursor,
    String? fallbackName,
  }) async =>
      [];
  @override
  Future<({int followers, int following, int posts})> loadUserStats(
          String authId) async =>
      (followers: 0, following: 0, posts: 0);
  @override
  Future<String> myRole() async => 'user';
  @override
  Future<String> myAuthId() async => 'my_id';
  @override
  Future<StoryRing?> fetchAuthorStories(String authId,
          {String? authorName, String? authorAvatarFileId}) async =>
      null;
}

void main() {
  testWidgets('LiveCreatorProfileSheet renders collapsed Image 1 and expands to Image 2', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(390, 844));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    final room = LiveRoom(
      id: 'room_123',
      hostId: 'host_456',
      hostName: 'REDGE',
      hostAvatarFileId: '',
      title: 'Acoustic Night',
      mode: 'solo',
      status: 'live',
      zegoRoomId: 'zego_123',
      viewerCount: 2851,
      coHostIds: [],
      startedAt: DateTime.now().toIso8601String(),
    );

    bool messageTapped = false;
    bool roseTapped = false;
    bool followToggled = false;
    bool shareTapped = false;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socialRepositoryProvider.overrideWithValue(_MockSocialRepo()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Stack(
              children: [
                // Simulated live video stream in background
                Container(
                  color: Colors.deepPurple.shade900,
                  child: const Center(
                    child: Text('Live Video Playing Behind'),
                  ),
                ),
                LiveCreatorProfileSheet(
                  room: room,
                  isFollowing: false,
                  onToggleFollow: () => followToggled = true,
                  onOpenMessage: () => messageTapped = true,
                  onSendRose: () => roseTapped = true,
                  onShare: () => shareTapped = true,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // ─── Phase 1: Verify Collapsed State (Reference Image 1) ───────────────
    // 1. Text elements
    expect(find.text('@redge'), findsOneWidget);
    expect(find.text('🎀 REDGE 🎸'), findsOneWidget);
    expect(find.text('Tango Artist'), findsOneWidget);
    expect(find.text('Philippines'), findsOneWidget);
    expect(find.textContaining('Some feelings sound better on guitar'), findsOneWidget);

    // 2. Stats
    expect(find.text('Earned'), findsOneWidget);
    expect(find.text('💎 4.92M'), findsOneWidget);
    expect(find.text('Lives'), findsOneWidget);
    expect(find.text('1,905'), findsOneWidget);
    expect(find.text('Followers'), findsOneWidget);
    expect(find.text('14.51K'), findsOneWidget);
    expect(find.text('Fans'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    // Top bar elements (collapsed state)
    expect(find.byIcon(Icons.reply_rounded), findsOneWidget);
    expect(find.byIcon(Icons.more_vert_rounded), findsOneWidget);

    // Test share button tap
    await tester.tap(find.byIcon(Icons.reply_rounded).first);
    await tester.pump();
    expect(shareTapped, isTrue);

    // 3. Actions
    expect(find.text('Follow'), findsOneWidget);
    expect(find.text('Message Me'), findsOneWidget);
    expect(find.text('🌹'), findsOneWidget);

    // Test follow tap: optimistic toggle to Star & follower count increment
    await tester.tap(find.text('Follow'));
    await tester.pump();
    expect(followToggled, isTrue);
    expect(find.byKey(const ValueKey('star')), findsOneWidget);
    expect(find.text('14.52K'), findsOneWidget);

    // Test Message Me tap
    await tester.tap(find.text('Message Me'));
    await tester.pump();
    expect(messageTapped, isTrue);

    // Test Rose tap
    await tester.tap(find.text('🌹'));
    await tester.pump();
    expect(roseTapped, isTrue);

    expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsWidgets);

    // ─── Phase 2: Swipe Up to Expand (Second Pop: Uploaded Reference) ───────
    // Tap swipe up chevron to expand DraggableScrollableSheet
    await tester.tap(find.byIcon(Icons.keyboard_arrow_up_rounded).first);
    await tester.pumpAndSettle();

    // Check expanded items:
    // Creator handle in top bar
    expect(find.text('@redge'), findsOneWidget);
    // 3-dots and Close buttons in top bar
    expect(find.byIcon(Icons.more_horiz_rounded), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);

    // 3 Tabs: All, Videos, Exclusive
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Videos'), findsOneWidget);
    expect(find.text('Exclusive'), findsOneWidget);

    // 3-column media grid
    expect(find.byType(SliverGrid), findsOneWidget);

    // Test tab switching
    await tester.tap(find.text('Videos'));
    await tester.pumpAndSettle();
    expect(find.text('Videos'), findsOneWidget);

    await tester.tap(find.text('Exclusive'));
    await tester.pumpAndSettle();
    expect(find.text('Exclusive'), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('All'), findsOneWidget);

    // ─── Phase 3: Verify 3-Dots Menu (Reference Image) ──────────────────────
    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.pumpAndSettle();

    expect(find.text('@redge'), findsWidgets);
    expect(find.text('Make Admin'), findsOneWidget);
    expect(find.text('Block'), findsOneWidget);
    expect(find.text('Mute'), findsOneWidget);
    expect(find.text('Kick Out'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
  });

  testWidgets('LiveCreatorProfileSheet top header is responsive and respects topPadding', (tester) async {
    for (final width in [360.0, 390.0, 428.0]) {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1.0;
      await tester.binding.setSurfaceSize(Size(width, 844));

      final room = LiveRoom(
        id: 'room_resp',
        hostId: 'host_resp',
        hostName: 'REDGE',
        hostAvatarFileId: '',
        title: 'Responsive Test',
        mode: 'solo',
        status: 'live',
        zegoRoomId: 'zego_resp',
        viewerCount: 100,
        coHostIds: [],
        startedAt: DateTime.now().toIso8601String(),
      );

      bool closed = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            socialRepositoryProvider.overrideWithValue(_MockSocialRepo()),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: LiveCreatorProfileSheet(
                room: room,
                topPadding: 48.0,
                isFollowing: false,
                onToggleFollow: () {},
                onOpenMessage: () {},
                onSendRose: () {},
                onClose: () => closed = true,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify top header elements are visible and properly laid out
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsWidgets);
      expect(find.byIcon(Icons.reply_rounded), findsOneWidget);
      expect(find.byIcon(Icons.more_vert_rounded), findsOneWidget);

      // Verify back button taps correctly
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded).first);
      await tester.pump();
      expect(closed, isTrue);
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('Tapping creator post opens ProfilePostViewerScreen matching user profile UI', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(390, 844));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    final room = LiveRoom(
      id: 'room_123',
      hostId: 'host_456',
      hostName: 'REDGE',
      hostAvatarFileId: '',
      title: 'Acoustic Night',
      mode: 'solo',
      status: 'live',
      zegoRoomId: 'zego_123',
      viewerCount: 2851,
      coHostIds: [],
      startedAt: DateTime.now().toIso8601String(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socialRepositoryProvider.overrideWithValue(_MockSocialRepo()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: LiveCreatorProfileSheet(
              room: room,
              isFollowing: false,
              onToggleFollow: () {},
              onOpenMessage: () {},
              onSendRose: () {},
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Expand sheet so media grid is visible
    await tester.tap(find.byIcon(Icons.keyboard_arrow_up_rounded).first);
    await tester.pumpAndSettle();

    // Tap first media item
    final gridFinder = find.byType(SliverGrid);
    expect(gridFinder, findsOneWidget);

    await tester.tap(
      find.descendant(of: gridFinder, matching: find.byType(GestureDetector)).first,
    );
    await tester.pumpAndSettle();

    // Verify ProfilePostViewerScreen is open with same UI as user profile
    expect(find.byType(ProfilePostViewerScreen), findsOneWidget);
    expect(find.text('Follow'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);

    // Tap back button to return
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pumpAndSettle();

    expect(find.byType(ProfilePostViewerScreen), findsNothing);
    expect(find.byType(LiveCreatorProfileSheet), findsOneWidget);
  });

  testWidgets(
      'ProfilePostViewerScreen like, share, comments, and gift icons are functional',
      (tester) async {
    final mockSocial = _MockSocialRepo();
    bool shareCalled = false;
    bool giftCalled = false;
    final initialPost = FeedPost(
      id: 'post_test_001',
      authorId: 'creator_01',
      authorName: 'Creator Test',
      authorAvatarFileId: '',
      imageFileId: 'assets/images/live/creator_media_01.jpg',
      caption: 'Testing interactive post actions',
      likeCount: 50,
      commentCount: 2,
      liked: false,
      createdAt: DateTime.now().toIso8601String(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socialRepositoryProvider.overrideWithValue(mockSocial),
        ],
        child: MaterialApp(
          home: ProfilePostViewerScreen(
            post: initialPost,
            authorName: 'Creator Test',
            authorAvatar: '',
            onShare: () => shareCalled = true,
            onSendGift: () => giftCalled = true,
            onToggleLike: (before) async => before.copyWith(
              liked: !before.liked,
              likeCount:
                  before.liked ? before.likeCount - 1 : before.likeCount + 1,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // 1. Verify like icon toggles correctly
    expect(find.text('50'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.favorite_border_rounded));
    await tester.pumpAndSettle();
    expect(find.text('51'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

    // 2. Verify share icon works
    await tester.tap(find.byIcon(LucideIcons.share2));
    await tester.pumpAndSettle();
    expect(shareCalled, isTrue);

    // 3. Verify gift icon opens gift sheet and picking gift triggers callback and burst
    await tester.tap(find.byIcon(CupertinoIcons.gift_fill));
    await tester.pumpAndSettle();
    expect(find.text('Send a Gift'), findsOneWidget);
    expect(find.text('Heart'), findsOneWidget);
    await tester.tap(find.text('Heart'));
    await tester.pump();
    expect(giftCalled, isTrue);
    expect(find.text('Sent Heart!'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pumpAndSettle();

    // 4. Verify comments icon opens comment sheet and allows adding comment
    await tester.tap(find.byIcon(LucideIcons.messageCircleMore));
    await tester.pumpAndSettle();
    expect(find.textContaining('Comments'), findsWidgets);
    expect(find.text('Add a comment...'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Awesome post!');
    await tester.tap(find.byIcon(Icons.arrow_upward_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Awesome post!'), findsOneWidget);

    // 5. Verify clicking commenter profile directly opens ProfileViewScreen
    expect(find.text('You'), findsWidgets);
    await tester.tap(find.text('You').first);
    await tester.pumpAndSettle();
    expect(find.byType(ProfileViewScreen), findsOneWidget);
  });

  testWidgets('LiveCreatorProfileSheet shows Unfollow, Message, Heart, and Gift buttons when followed', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(390, 844));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    final room = LiveRoom(
      id: 'room_followed',
      hostId: 'host_followed',
      hostName: 'Jenni',
      hostAvatarFileId: '',
      title: 'Acoustic Jam',
      mode: 'solo',
      status: 'live',
      zegoRoomId: 'zego_followed',
      viewerCount: 1500,
      coHostIds: [],
      startedAt: DateTime.now().toIso8601String(),
    );

    bool followToggled = false;
    bool messageTapped = false;
    bool fanTapped = false;
    bool giftTapped = false;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          socialRepositoryProvider.overrideWithValue(_MockSocialRepo()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: LiveCreatorProfileSheet(
              room: room,
              isFollowing: true,
              onToggleFollow: () => followToggled = true,
              onOpenMessage: () => messageTapped = true,
              onOpenBecomeAFan: () => fanTapped = true,
              onSendRose: () => giftTapped = true,
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Expand the sheet to show creator profile action buttons
    await tester.tap(find.byIcon(Icons.keyboard_arrow_up_rounded).first);
    await tester.pumpAndSettle();

    // 1. Verify Unfollow button is present
    expect(find.text('Unfollow'), findsOneWidget);

    // 2. Verify Message button with near_me_outlined icon is present
    expect(find.text('Message'), findsOneWidget);
    expect(find.byIcon(Icons.near_me_outlined), findsOneWidget);

    // 3. Verify Fan Heart circle button has LucideIcons.heartPlus initially
    expect(find.byIcon(LucideIcons.heartPlus), findsOneWidget);

    // 4. Verify Gift circle button is present
    expect(find.byIcon(LucideIcons.gift), findsWidgets);

    // Test button taps while in followed state
    await tester.tap(find.text('Message'));
    await tester.pump();
    expect(messageTapped, isTrue);

    // Tap fan heart icon (LucideIcons.heartPlus)
    await tester.tap(find.byIcon(LucideIcons.heartPlus));
    await tester.pump();
    expect(fanTapped, isTrue);

    // After tap, it transitions to red heart
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    expect(find.byIcon(LucideIcons.heartPlus), findsNothing);

    // Tap again to toggle back to plain heart with + attached
    await tester.tap(find.byIcon(Icons.favorite_rounded));
    await tester.pump();
    expect(find.byIcon(LucideIcons.heartPlus), findsOneWidget);

    await tester.tap(find.byIcon(LucideIcons.gift).first);
    await tester.pump();
    expect(giftTapped, isTrue);

    // Tapping Unfollow transitions back to Follow state
    await tester.tap(find.text('Unfollow'));
    await tester.pump();
    expect(followToggled, isTrue);
    expect(find.text('Follow'), findsOneWidget);
  });
}
