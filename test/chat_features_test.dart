import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:amoraliv/core/presence/presence_status.dart';
import 'package:amoraliv/core/widgets/presence_avatar.dart';
import 'package:amoraliv/features/calls/data/calls_repository.dart';
import 'package:amoraliv/features/chat/data/chat_repository.dart';
import 'package:amoraliv/features/chat/presentation/chat_list_screen.dart';
import 'package:amoraliv/features/chat/presentation/create_new_list_screen.dart';
import 'package:amoraliv/features/chat/presentation/new_group_screen.dart';
import 'package:amoraliv/features/chat/presentation/new_message_screen.dart';
import 'package:amoraliv/features/history/presentation/history_screen.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/wallet/data/wallet_repository.dart';
import 'package:amoraliv/features/live/data/live_repository.dart';

class _FakeChatRepo extends Fake implements ChatRepository {
  @override
  Future<List<ChatThread>> listMyThreads({int limit = 20}) async => [];

  @override
  Future<String> displayNameFor(String authId) async => 'Test User';

  @override
  Future<ChatThread> openThreadWith(
    String otherAuthId, {
    String? displayName,
    String? avatarUrl,
    String? assetAvatar,
    bool? isOnline,
  }) async => ChatThread(
        id: 'test_thread_$otherAuthId',
        boyId: 'test_user',
        girlId: otherAuthId,
        otherAuthId: otherAuthId,
        lastMessagePreview: 'Hello',
        lastMessageAt: DateTime.now(),
        unread: 0,
      );
}

class _FakeProfileRepo extends Fake implements ProfileRepository {
  @override
  Future<({DateTime? lastActiveAt, String? presenceStatus})> presenceFor(String authId) async =>
      (lastActiveAt: null, presenceStatus: 'online');
}

class _FakeSocialRepo extends Fake implements SocialRepository {
  @override
  String avatarUrl(String? fileId) => '';
}

class _FakeWalletRepo extends Fake implements WalletRepository {
  @override
  Future<WalletState> loadWallet() async => WalletState(
        coinBalance: 500,
        earningsCoins: 0,
        lifetimeSpent: 0,
        lifetimeEarned: 0,
      );
  @override
  Future<List<CoinPackage>> listPackages({bool force = false}) async => [];
}

class _FakeLiveRepo extends Fake implements LiveRepository {
  @override
  Future<List<LiveGift>> catalog() async => [];
}

class _FakeCallsRepo extends Fake implements CallsRepository {
  @override
  Future<List<CallHistoryItem>> loadHistory({int limit = 12}) async => [];
}

void main() {
  setUp(() {
    if (sl.isRegistered<ChatRepository>()) sl.unregister<ChatRepository>();
    if (sl.isRegistered<ProfileRepository>()) sl.unregister<ProfileRepository>();
    if (sl.isRegistered<SocialRepository>()) sl.unregister<SocialRepository>();
    if (sl.isRegistered<WalletRepository>()) sl.unregister<WalletRepository>();
    if (sl.isRegistered<LiveRepository>()) sl.unregister<LiveRepository>();
    if (sl.isRegistered<CallsRepository>()) sl.unregister<CallsRepository>();

    sl.registerSingleton<ChatRepository>(_FakeChatRepo());
    sl.registerSingleton<ProfileRepository>(_FakeProfileRepo());
    sl.registerSingleton<SocialRepository>(_FakeSocialRepo());
    sl.registerSingleton<WalletRepository>(_FakeWalletRepo());
    sl.registerSingleton<LiveRepository>(_FakeLiveRepo());
    sl.registerSingleton<CallsRepository>(_FakeCallsRepo());
  });

  Widget wrapWithTheme(Widget child) {
    return ProviderScope(
      child: MaterialApp(
        theme: buildLightTheme(),
        home: child,
      ),
    );
  }

  testWidgets('ChatListScreen header has search and new message icons, and no refresh icon',
      (tester) async {
    await tester.pumpWidget(wrapWithTheme(const ChatListScreen()));
    await tester.pumpAndSettle();

    // Verify refresh icon is NOT present
    expect(find.byIcon(LucideIcons.refreshCw), findsNothing);
    // Verify notification/bell icon is NOT present in chat list header
    expect(find.byIcon(LucideIcons.bell), findsNothing);

    // Verify search icon and new message icon ARE present
    expect(find.byIcon(LucideIcons.search), findsOneWidget);
    expect(find.byIcon(LucideIcons.squarePen), findsOneWidget);

    // Tapping search icon opens inline search bar
    await tester.tap(find.byIcon(LucideIcons.search));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Search creators or conversations...'), findsOneWidget);
    expect(find.text('Creators'), findsOneWidget);

    // Default creators like REDGE and Nicole appear in search results
    expect(find.text('🎀REDGE🎸'), findsOneWidget);
    expect(find.text('Nicole'), findsOneWidget);
  });

  testWidgets('HistoryScreen (Chat tab) header has search and new message icons, and no refresh/bell icons',
      (tester) async {
    await tester.pumpWidget(wrapWithTheme(const HistoryScreen()));
    await tester.pumpAndSettle();

    // Verify refresh icon is NOT present
    expect(find.byIcon(LucideIcons.refreshCcw), findsNothing);
    // Verify notification bell is NOT present
    expect(find.byIcon(LucideIcons.bell), findsNothing);

    // Verify search icon and new message icon ARE present
    expect(find.byIcon(LucideIcons.search), findsOneWidget);
    expect(find.byIcon(LucideIcons.squarePen), findsOneWidget);

    // Tapping search icon opens inline search bar
    await tester.tap(find.byIcon(LucideIcons.search));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Search creators or conversations...'), findsOneWidget);
    expect(find.text('Creators'), findsOneWidget);

    // Default creators appear in search results
    expect(find.text('🎀REDGE🎸'), findsOneWidget);
    expect(find.text('Nicole'), findsOneWidget);
  });

  testWidgets('NewMessageScreen shows action rows and creators list', (tester) async {
    await tester.pumpWidget(wrapWithTheme(const NewMessageScreen()));
    await tester.pumpAndSettle();

    // Action rows matching reference Image 1
    expect(find.text('Invite Friend'), findsOneWidget);
    expect(find.text('New Group'), findsOneWidget);
    expect(find.text('Premium Message'), findsOneWidget);
    expect(find.text('New Folder'), findsOneWidget);

    // Creators list
    expect(find.text('🎀REDGE🎸'), findsOneWidget);
    expect(find.text('Nicole'), findsOneWidget);
  });

  testWidgets('CreateNewListScreen has list name input, 0/12 counter, add chats and gradient button',
      (tester) async {
    await tester.pumpWidget(wrapWithTheme(const CreateNewListScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Create New List'), findsNWidgets(2)); // Title in AppBar + Button text
    expect(find.text('List Name'), findsWidgets);
    expect(find.text('0/12'), findsOneWidget);
    expect(find.text('Included chats'), findsOneWidget);
    expect(find.text('Add Chats'), findsOneWidget);

    // Enter text and verify counter updates
    await tester.enterText(find.byType(TextField).first, 'VIP Group');
    await tester.pumpAndSettle();
    expect(find.text('9/12'), findsOneWidget);
  });

  testWidgets('NewGroupScreen shows empty state and invite friends button', (tester) async {
    await tester.pumpWidget(wrapWithTheme(const NewGroupScreen()));
    await tester.pumpAndSettle();

    expect(find.text('New Group'), findsOneWidget);
    expect(find.text('No contacts on AmoraLiv yet.'), findsOneWidget);
    expect(find.text('Invite your friends to start chatting!'), findsOneWidget);
    expect(find.text('Invite friends'), findsOneWidget);
  });

  test('ChatRepository.nameFor resolves real creator names and never returns User · \$tail', () {
    expect(ChatRepository.nameFor('user_aarohi'), 'Aarohi Roy');
    expect(ChatRepository.nameFor('creator_nicole'), 'Nicole');
    expect(ChatRepository.nameFor('creator_redge'), '🎀REDGE🎸');
    expect(ChatRepository.nameFor('creator_alice'), 'Alice');
    expect(ChatRepository.nameFor('creator_bob'), 'Bob');
    expect(ChatRepository.nameFor('mock_frank'), 'Frank');
    // Test friendly name formatting for custom ids
    expect(ChatRepository.nameFor('user_john_doe'), 'John Doe');
    expect(ChatRepository.nameFor('user_aarohi').startsWith('User ·'), isFalse);
  });

  testWidgets('PresenceAvatar shows green dot only when online, no dot when offline', (tester) async {
    // 1. When offline -> NO dot is rendered
    await tester.pumpWidget(wrapWithTheme(
      const PresenceAvatar(
        size: 50,
        displayName: 'Offline Creator',
        presence: PresenceKind.offline,
        showDot: true,
      ),
    ));
    await tester.pumpAndSettle();

    // Check no green dot or dot container is rendered
    expect(find.byType(Positioned), findsNothing);

    // 2. When online -> green dot is rendered
    await tester.pumpWidget(wrapWithTheme(
      const PresenceAvatar(
        size: 50,
        displayName: 'Online Creator',
        presence: PresenceKind.online,
        showDot: true,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byType(Positioned), findsOneWidget);
  });
}
