import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amoraliv/features/live/data/live_repository.dart';
import 'package:amoraliv/features/live/presentation/live_creator_profile_sheet.dart';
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

    // Top bar elements (Image 1 collapsed state)
    expect(find.text('Tap to Join'), findsOneWidget);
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

    // ─── Phase 2: Swipe Up to Expand (Second Pop: Uploaded Reference) ───────
    // Tap the swipe up chevron to expand DraggableScrollableSheet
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

      // Verify all 4 top header elements are visible and properly laid out
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.text('Tap to Join'), findsOneWidget);
      expect(find.byIcon(Icons.reply_rounded), findsOneWidget);
      expect(find.byIcon(Icons.more_vert_rounded), findsOneWidget);

      // Verify back button taps correctly
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pump();
      expect(closed, isTrue);
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    await tester.binding.setSurfaceSize(null);
  });
}
