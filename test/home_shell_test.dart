import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:amoraliv/features/home/presentation/home_shell.dart';

void main() {
  testWidgets('AmoraLivBottomNav renders exact redesigned UI with Feed, Live, Chat, Profile and Center Video Button', (tester) async {
    int tappedIndex = -1;
    bool createdTapped = false;

    const items = [
      AmoraLivNavItem(icon: Icons.thumb_up_rounded, label: 'Feed'),
      AmoraLivNavItem(icon: Icons.live_tv_rounded, label: 'Live'),
      AmoraLivNavItem(icon: Icons.chat_rounded, label: 'Chat'),
      AmoraLivNavItem(icon: Icons.person_rounded, label: 'Profile'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: StatefulBuilder(
            builder: (context, setState) {
              return AmoraLivBottomNav(
                items: items,
                currentIndex: tappedIndex == -1 ? 0 : tappedIndex,
                onTap: (i) {
                  setState(() => tappedIndex = i);
                },
                onCreate: () => createdTapped = true,
              );
            },
          ),
        ),
      ),
    );

    // 1. Check all 4 tab labels are present
    expect(find.text('Feed'), findsOneWidget);
    expect(find.text('Live'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);

    // 2. Check the center pink floating video camera button
    expect(find.byIcon(Icons.videocam_rounded), findsOneWidget);

    // 3. Test tapping each tab
    await tester.tap(find.text('Live'));
    await tester.pump();
    expect(tappedIndex, 1);

    await tester.tap(find.text('Chat'));
    await tester.pump();
    expect(tappedIndex, 2);

    await tester.tap(find.text('Profile'));
    await tester.pump();
    expect(tappedIndex, 3);

    await tester.tap(find.text('Feed'));
    await tester.pump();
    expect(tappedIndex, 0);

    // 4. Test tapping center video camera button
    await tester.tap(find.byIcon(Icons.videocam_rounded));
    await tester.pump();
    expect(createdTapped, isTrue);
  });

  testWidgets('AmoraLivBottomNav renders 5 sections: For You, Following, Explore, Coins, Chat', (tester) async {
    int tappedIndex = -1;
    bool createdTapped = false;

    const items = [
      AmoraLivNavItem(icon: Icons.thumb_up_rounded, label: 'For You'),
      AmoraLivNavItem(icon: Icons.groups_rounded, label: 'Following'),
      AmoraLivNavItem(icon: Icons.search_rounded, label: 'Explore'),
      AmoraLivNavItem(isCoins: true, label: 'Coins'),
      AmoraLivNavItem(icon: Icons.chat_outlined, label: 'Chat'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: StatefulBuilder(
            builder: (context, setState) {
              return AmoraLivBottomNav(
                items: items,
                currentIndex: tappedIndex == -1 ? 0 : tappedIndex,
                onTap: (i) {
                  setState(() => tappedIndex = i);
                },
                onCreate: () => createdTapped = true,
              );
            },
          ),
        ),
      ),
    );

    // 1. Check all 5 tab labels are present
    expect(find.text('For You'), findsOneWidget);
    expect(find.text('Following'), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('Coins'), findsOneWidget);
    expect(find.text('Chat'), findsOneWidget);

    // 2. Check the center pink floating video camera button
    expect(find.byIcon(Icons.videocam_rounded), findsOneWidget);

    // 3. Test tapping each tab
    await tester.tap(find.text('Following'));
    await tester.pump();
    expect(tappedIndex, 1);

    await tester.tap(find.text('Explore'));
    await tester.pump();
    expect(tappedIndex, 2);

    await tester.tap(find.text('Coins'));
    await tester.pump();
    expect(tappedIndex, 3);

    await tester.tap(find.text('Chat'));
    await tester.pump();
    expect(tappedIndex, 4);

    await tester.tap(find.text('For You'));
    await tester.pump();
    expect(tappedIndex, 0);

    // 4. Test tapping center video camera button
    await tester.tap(find.byIcon(Icons.videocam_rounded));
    await tester.pump();
    expect(createdTapped, isTrue);
  });

  testWidgets('AmoraLivBottomNav has taller bar height and video camera button floating on top', (tester) async {
    const items = [
      AmoraLivNavItem(icon: Icons.thumb_up_rounded, label: 'Feed'),
      AmoraLivNavItem(icon: Icons.live_tv_rounded, label: 'Live'),
      AmoraLivNavItem(icon: Icons.chat_rounded, label: 'Chat'),
      AmoraLivNavItem(icon: Icons.person_rounded, label: 'Profile'),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: AmoraLivBottomNav(
            items: items,
            currentIndex: 0,
            onTap: (_) {},
            onCreate: () {},
          ),
        ),
      ),
    );

    // Verify navigation bar has increased height (>= 68.0)
    final navBox = tester.renderObject(find.byType(AmoraLivBottomNav)) as RenderBox;
    expect(navBox.size.height, greaterThanOrEqualTo(68.0));

    // Verify floating center video camera button exists
    expect(find.byIcon(Icons.videocam_rounded), findsOneWidget);
  });

  testWidgets('AmoraLivBottomNav can slide offscreen smoothly via AnimatedSlide', (tester) async {
    const items = [
      AmoraLivNavItem(icon: Icons.thumb_up_rounded, label: 'Feed'),
      AmoraLivNavItem(icon: Icons.live_tv_rounded, label: 'Live'),
      AmoraLivNavItem(icon: Icons.chat_rounded, label: 'Chat'),
      AmoraLivNavItem(icon: Icons.person_rounded, label: 'Profile'),
    ];

    bool navVisible = true;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            return Scaffold(
              body: Stack(
                children: [
                  Positioned.fill(
                    child: Container(color: Colors.white),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 160),
                      offset: navVisible ? Offset.zero : const Offset(0, 1.35),
                      child: AmoraLivBottomNav(
                        items: items,
                        currentIndex: 0,
                        onTap: (_) {},
                        onCreate: () {},
                      ),
                    ),
                  ),
                ],
              ),
              floatingActionButton: FloatingActionButton(
                onPressed: () => setState(() => navVisible = !navVisible),
              ),
            );
          },
        ),
      ),
    );

    expect(find.byType(AmoraLivBottomNav), findsOneWidget);

    // Tap to hide
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    // Verify slide offset is non-zero
    final slide = tester.widget<AnimatedSlide>(find.byType(AnimatedSlide));
    expect(slide.offset, const Offset(0, 1.35));
  });
}
