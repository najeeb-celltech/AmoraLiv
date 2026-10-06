import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:amoraliv/features/live/data/live_repository.dart';
import 'package:amoraliv/features/live/presentation/live_creator_profile_sheet.dart';
import 'package:amoraliv/features/profile/data/blocked_users_provider.dart';
import 'package:amoraliv/features/profile/presentation/blocked_users_screen.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/social/presentation/social_providers.dart';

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
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('3 Dots menu opens Reference Image 1, Report Sheet Image 3, and Block Sheet Image 2', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(390, 844));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    final room = LiveRoom(
      id: 'room_101',
      hostId: 'host_redge',
      hostName: 'REDGE',
      hostAvatarFileId: '',
      title: 'Acoustic Jam',
      mode: 'solo',
      status: 'live',
      zegoRoomId: 'zego_101',
      viewerCount: 1500,
      coHostIds: [],
      startedAt: DateTime.now().toIso8601String(),
    );

    bool closed = false;
    final container = ProviderContainer(
      overrides: [
        socialRepositoryProvider.overrideWithValue(_MockSocialRepo()),
      ],
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: LiveCreatorProfileSheet(
              room: room,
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

    // ─── 1. Tap 3 dots in collapsed top bar to open Reference Image 1 menu ──
    final moreBtn = find.byIcon(Icons.more_vert_rounded).first;
    expect(moreBtn, findsOneWidget);
    await tester.tap(moreBtn);
    await tester.pumpAndSettle();

    // Verify all Reference Image 1 items are present
    expect(find.text('Amora Cards'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Send Gift'), findsOneWidget);
    expect(find.text('Report This Content'), findsOneWidget);
    expect(find.text('Report user'), findsOneWidget);
    expect(find.text('Block user'), findsOneWidget);

    // ─── 2. Test Report User flow (Reference Image 3) ───────────────────────
    await tester.tap(find.text('Report user'));
    await tester.pumpAndSettle();

    // Verify Reference Image 3 items
    expect(find.text('What would you like to report?'), findsOneWidget);
    expect(find.text('Avatar'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Profile description'), findsOneWidget);

    // Tap 'Username' to submit report
    await tester.tap(find.text('Username'));
    await tester.pumpAndSettle();
    // ─── 3. Test Block User flow (Reference Image 2) ────────────────────────
    // Tap 3 dots again
    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await tester.pumpAndSettle();

    // Tap 'Block user'
    await tester.tap(find.text('Block user'));
    await tester.pumpAndSettle();

    // Verify Reference Image 2 items
    expect(find.text('Block REDGE'), findsOneWidget);
    expect(find.textContaining("Blocked user won't be able to message you"), findsOneWidget);
    expect(find.text("You can no longer access blocked user's content."), findsOneWidget);
    expect(find.text('You can unblock user at any time.'), findsOneWidget);
    expect(find.text('All new or future accounts by user will be blocked.'), findsOneWidget);
    expect(find.text('Block'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);

    // Tap 'Block' button
    await tester.tap(find.text('Block'));
    await tester.pumpAndSettle();

    // Verify closed was triggered and user is in blocked list
    expect(closed, isTrue);
    final blockedList = container.read(blockedUsersProvider);
    expect(blockedList.length, 1);
    expect(blockedList.first.id, 'host_redge');
    expect(blockedList.first.displayName, 'REDGE');

    // ─── 4. Verify BlockedUsersScreen shows the blocked user & can unblock ──
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: BlockedUsersScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Blocked user REDGE should be visible
    expect(find.text('REDGE'), findsOneWidget);
    expect(find.text('Unblock'), findsOneWidget);

    // Tap Unblock
    await tester.tap(find.text('Unblock'));
    await tester.pumpAndSettle();

    // Should now show empty state: "No blocked users"
    expect(container.read(blockedUsersProvider).isEmpty, isTrue);
    expect(find.text('No blocked users'), findsOneWidget);
  });
}
