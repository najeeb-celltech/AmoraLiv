import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:amoraliv/features/chat/data/chat_repository.dart';
import 'package:amoraliv/features/chat/presentation/chat_list_screen.dart';
import 'package:amoraliv/features/chat/presentation/chat_requests_screen.dart';
import 'package:amoraliv/features/chat/presentation/chat_thread_screen.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';

class _FakeChatRepo extends Fake implements ChatRepository {
  @override
  Future<List<ChatThread>> listMyThreads({int limit = 20}) async => [];

  @override
  Future<String> displayNameFor(String authId) async => 'Test User';
}

class _FakeProfileRepo extends Fake implements ProfileRepository {
  @override
  Future<({DateTime? lastActiveAt, String? presenceStatus})> presenceFor(String authId) async =>
      (lastActiveAt: null, presenceStatus: 'online');
}

void main() {
  setUp(() {
    if (sl.isRegistered<ChatRepository>()) sl.unregister<ChatRepository>();
    if (sl.isRegistered<ProfileRepository>()) sl.unregister<ProfileRepository>();

    sl.registerSingleton<ChatRepository>(_FakeChatRepo());
    sl.registerSingleton<ProfileRepository>(_FakeProfileRepo());
  });

  Widget wrapWithTheme(Widget child, {bool dark = false}) {
    return ProviderScope(
      child: MaterialApp(
        theme: dark ? buildDarkTheme() : buildLightTheme(),
        home: child,
      ),
    );
  }

  testWidgets('ChatListScreen top header has chat requests icon', (tester) async {
    await tester.pumpWidget(wrapWithTheme(const ChatListScreen()));
    await tester.pumpAndSettle();

    // Verify chat requests icon is in header
    expect(find.byIcon(LucideIcons.messageSquareDot), findsOneWidget);
    expect(find.byTooltip('Chat requests'), findsOneWidget);
  });

  testWidgets('Tapping chat requests icon in ChatListScreen opens ChatRequestsScreen', (tester) async {
    await tester.pumpWidget(wrapWithTheme(const ChatListScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Chat requests'));
    await tester.pumpAndSettle();

    expect(find.byType(ChatRequestsScreen), findsOneWidget);
    expect(find.text('Chat Requests'), findsOneWidget);
  });

  testWidgets('ChatRequestsScreen renders reference UI in Light and Dark mode', (tester) async {
    // 1. Light Mode
    await tester.pumpWidget(wrapWithTheme(const ChatRequestsScreen(), dark: false));
    await tester.pumpAndSettle();

    expect(find.text('Chat Requests'), findsOneWidget);
    expect(find.text('Requests'), findsOneWidget);

    // Verify horizontal avatars
    expect(find.text('Frank'), findsWidgets);
    expect(find.text('Grace'), findsWidgets);
    expect(find.text('Hank'), findsWidgets);
    expect(find.text('Ivy'), findsOneWidget);
    expect(find.text('Jack'), findsOneWidget);

    // Verify request messages
    expect(find.text('Hi there!'), findsOneWidget);
    expect(find.text('How are you?'), findsOneWidget);
    expect(find.text("Let's chat!"), findsOneWidget);

    // 2. Dark Mode
    await tester.pumpWidget(wrapWithTheme(const ChatRequestsScreen(), dark: true));
    await tester.pumpAndSettle();

    expect(find.text('Chat Requests'), findsOneWidget);
    expect(find.text('Requests'), findsOneWidget);
    expect(find.text('Frank'), findsWidgets);
  });

  testWidgets('Tapping any chat request shows Not a Follower popup with Cancel and Continue', (tester) async {
    await tester.pumpWidget(wrapWithTheme(const ChatRequestsScreen()));
    await tester.pumpAndSettle();

    // Tap on Frank in the requests list
    await tester.tap(find.text('Hi there!'));
    await tester.pumpAndSettle();

    // Verify popup elements
    expect(find.text('Not a Follower'), findsOneWidget);
    expect(find.text('You are not a follower yet.\nWould you like to continue to chat?'), findsOneWidget);
    expect(find.byIcon(Icons.person_add_alt_1_rounded), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    // Tap Cancel -> closes popup
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Not a Follower'), findsNothing);

    // Tap again -> opens popup
    await tester.tap(find.text('How are you?'));
    await tester.pumpAndSettle();
    expect(find.text('Not a Follower'), findsOneWidget);

    // Tap Continue -> navigates to ChatThreadScreen
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatThreadScreen), findsOneWidget);
    expect(find.text('Grace'), findsOneWidget);
  });
}
