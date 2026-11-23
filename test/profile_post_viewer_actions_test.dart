import 'package:amoraliv/core/widgets/amoraliv_icons.dart';
import 'package:amoraliv/features/profile/data/blocked_users_provider.dart';
import 'package:amoraliv/features/profile/presentation/profile_post_viewer_screen.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/support/presentation/user_report_modal.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

FeedPost _samplePost({String kind = 'post'}) {
  return FeedPost(
    id: 'post_99',
    authorId: 'creator_luna_42',
    authorName: 'Luna Star',
    authorAvatarFileId: 'assets/images/creator_alice.png',
    imageFileId: 'assets/images/koala_profile_cover.jpg',
    caption: 'Sunset vibes',
    likeCount: 120,
    commentCount: 5,
    liked: false,
    createdAt: DateTime(2026, 11, 20).toIso8601String(),
    kind: kind,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'Send Gift modal in ProfilePostViewerScreen uses AmoraCoinIcon instead of dollar-sign icon',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: ProfilePostViewerScreen(
              post: _samplePost(),
              authorName: 'Luna Star',
              authorAvatar: 'assets/images/creator_alice.png',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(CupertinoIcons.gift_fill));
      await tester.pumpAndSettle();

      expect(find.text('Send a Gift'), findsOneWidget);
      expect(find.byType(AmoraCoinIcon), findsWidgets);
      expect(find.byIcon(Icons.monetization_on_rounded), findsNothing);
      expect(find.byIcon(Icons.monetization_on), findsNothing);
      expect(find.byIcon(Icons.attach_money), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '3-dot button opens Block user and Report this content modal and completes Block user flow',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProfilePostViewerScreen(
                            post: _samplePost(),
                            authorName: 'Luna Star',
                            authorAvatar: 'assets/images/creator_alice.png',
                          ),
                        ),
                      );
                    },
                    child: const Text('Open Post'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Post'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePostViewerScreen), findsOneWidget);

      // 1. Tap 3-dot button -> opens options bottom sheet
      await tester.tap(find.byIcon(Icons.more_horiz));
      await tester.pumpAndSettle();

      expect(find.text('Block user'), findsOneWidget);
      expect(find.text('Report this content'), findsOneWidget);

      // 2. Tap Block user -> opens Block confirmation sheet, Cancel does not block
      await tester.tap(find.text('Block user'));
      await tester.pumpAndSettle();

      expect(find.text('Block Luna Star'), findsOneWidget);
      expect(
        find.text("You can no longer access blocked user's content."),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(container.read(blockedUsersProvider), isEmpty);
      expect(find.byType(ProfilePostViewerScreen), findsOneWidget);

      // 3. Re-open 3-dot -> Block user -> confirm Block -> blocks user & exits viewer
      await tester.tap(find.byIcon(Icons.more_horiz));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block user'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();

      final blocked = container.read(blockedUsersProvider);
      expect(blocked.length, 1);
      expect(blocked.first.id, 'creator_luna_42');
      expect(blocked.first.displayName, 'Luna Star');
      expect(find.byType(ProfilePostViewerScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '3-dot button -> Report this content completes reason selection, confirmation, and Submit flow',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: ProfilePostViewerScreen(
              post: _samplePost(kind: 'post'),
              authorName: 'Luna Star',
              authorAvatar: 'assets/images/creator_alice.png',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open 3-dot sheet -> tap Report this content
      await tester.tap(find.byIcon(Icons.more_horiz));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report this content'));
      await tester.pumpAndSettle();

      // Jumps straight to "Why are you reporting this?"
      expect(find.text('Why are you reporting this?'), findsOneWidget);
      expect(find.text('Spam'), findsOneWidget);

      // Select reason -> advances to confirmation step showing Post + Spam
      await tester.tap(find.text('Spam'));
      await tester.pumpAndSettle();

      expect(find.text("You're about to submit your report"), findsOneWidget);
      expect(find.text('Post'), findsOneWidget);
      expect(find.text('Spam'), findsOneWidget);
      expect(find.text('Submit'), findsOneWidget);
      expect(find.text('Block user'), findsOneWidget);

      // Submit report
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();

      expect(
        find.text('Report submitted. Thank you for keeping AmoraLiv safe.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Report this content on a Video post supports Block user from confirmation and leaves default UserReportModal unchanged',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ProfilePostViewerScreen(
                              post: _samplePost(kind: 'video'),
                              authorName: 'Luna Star',
                              authorAvatar: 'assets/images/creator_alice.png',
                            ),
                          ),
                        );
                      },
                      child: const Text('Open Video'),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        UserReportModal.show(
                          context,
                          targetUserId: 'creator_luna_42',
                          displayName: 'Luna Star',
                          handle: '@lunastar',
                        );
                      },
                      child: const Text('Default Report'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      // 1. Default UserReportModal (used elsewhere in app) still shows Step 1 (Avatar / Username)
      await tester.tap(find.text('Default Report'));
      await tester.pumpAndSettle();
      expect(find.text('What would you like to report?'), findsOneWidget);
      expect(find.text('Avatar'), findsOneWidget);
      expect(find.text('Username'), findsOneWidget);
      Navigator.of(tester.element(find.text('Avatar'))).pop();
      await tester.pumpAndSettle();

      // 2. Open video post -> 3-dot -> Report this content -> select reason -> Block user
      await tester.tap(find.text('Open Video'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.more_horiz));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Report this content'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Harassment or threats'));
      await tester.pumpAndSettle();

      expect(find.text('Video'), findsOneWidget);
      expect(find.text('Harassment or threats'), findsOneWidget);

      await tester.tap(find.text('Block user'));
      await tester.pumpAndSettle();

      expect(container.read(blockedUsersProvider).length, 1);
      expect(container.read(blockedUsersProvider).first.id, 'creator_luna_42');
      expect(find.byType(ProfilePostViewerScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ProfilePostViewerScreen displays user profile image at the bottom for own posts from All (default, koala, and custom avatar)',
    (tester) async {
      final ownPost = FeedPost(
        id: 'demo_post_1',
        authorId: 'me',
        authorName: 'AmoraLiv User',
        authorAvatarFileId: '',
        imageFileId: 'assets/images/couples/couple_01.jpg',
        caption: 'My profile video',
        likeCount: 100,
        commentCount: 5,
        liked: false,
        createdAt: DateTime.now().toIso8601String(),
        kind: 'video',
      );

      // Case 1: empty authorAvatar -> resolves to default user profile image (koala_profile_cover.jpg)
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: ProfilePostViewerScreen(
              post: ownPost,
              authorName: 'AmoraLiv User',
              authorAvatar: '',
            ),
          ),
        ),
      );
      await tester.pump();

      final koalaAvatarFinder = find.descendant(
        of: find.byType(ClipOval),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  'assets/images/koala_profile_cover.jpg',
        ),
      );
      expect(koalaAvatarFinder, findsOneWidget);

      // Case 2: authorAvatar == 'koala' -> also displays koala_profile_cover.jpg
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: ProfilePostViewerScreen(
              post: ownPost,
              authorName: 'AmoraLiv User',
              authorAvatar: 'koala',
            ),
          ),
        ),
      );
      await tester.pump();
      expect(koalaAvatarFinder, findsOneWidget);

      // Case 3: custom asset avatar -> displays that exact asset image
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: ProfilePostViewerScreen(
              post: ownPost,
              authorName: 'AmoraLiv User',
              authorAvatar: 'assets/images/admin_1.png',
            ),
          ),
        ),
      );
      await tester.pump();

      final customAvatarFinder = find.descendant(
        of: find.byType(ClipOval),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == 'assets/images/admin_1.png',
        ),
      );
      expect(customAvatarFinder, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Comments popup bottom bar blends seamlessly with sheet background and sending a gift shows gift icon only without box',
    (tester) async {
      final post = _samplePost(kind: 'video');
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: ProfilePostViewerScreen(
              post: post,
              authorName: 'Luna Star',
              authorAvatar: 'assets/images/admin_1.png',
            ),
          ),
        ),
      );
      await tester.pump();

      // 1. Open Comments popup and verify bottom input bar matches popup color (0xFF141218)
      await tester.tap(find.text('${post.commentCount}'));
      await tester.pumpAndSettle();

      expect(find.text('Add a comment...'), findsOneWidget);
      final bottomInputContainer = tester.widget<Container>(
        find
            .ancestor(
              of: find.byType(TextField),
              matching: find.byWidgetPredicate(
                (w) => w is Container && w.color == const Color(0xFF141218),
              ),
            )
            .first,
      );
      expect(bottomInputContainer.color, const Color(0xFF141218));
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color == const Color(0xFF1B1922),
        ),
        findsNothing,
      );

      // Close comments sheet
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // 2. Open Gift popup and tap first gift -> displays gift icon only (no box, no 'Sent ...!' text)
      await tester.tap(find.text('Gift'));
      await tester.pumpAndSettle();

      await tester.tap(find.text(kPostGifts.first.name));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.textContaining('Sent '), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).borderRadius ==
                  BorderRadius.circular(24) &&
              (w.decoration as BoxDecoration).color ==
                  Colors.black.withValues(alpha: 0.78),
        ),
        findsNothing,
      );
      // Gift icon Image is rendered inside the burst ScaleTransition
      expect(
        find.descendant(
          of: find.byType(ScaleTransition),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );

      // Let burst animation complete cleanly
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    },
  );
}
