import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:amoraliv/features/calls/data/calls_repository.dart';
import 'package:amoraliv/features/chat/data/chat_repository.dart';
import 'package:amoraliv/features/chat/presentation/chat_folder_detail_screen.dart';
import 'package:amoraliv/features/chat/presentation/chat_providers.dart';
import 'package:amoraliv/features/chat/presentation/new_message_screen.dart';
import 'package:amoraliv/features/history/presentation/history_screen.dart';
import 'package:amoraliv/features/live/data/live_repository.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/wallet/data/wallet_repository.dart';

class _FolderTestChatRepo extends Fake implements ChatRepository {
  @override
  Future<List<ChatThread>> listMyThreads({int limit = 20}) async => [
    ChatThread(
      id: 'th_maya',
      boyId: 'my_auth_id',
      girlId: 'mock_maya',
      otherAuthId: 'mock_maya',
      lastMessagePreview: 'Preview from Maya',
      lastMessageAt: DateTime.now().subtract(const Duration(minutes: 2)),
      unread: 0,
    ),
    ChatThread(
      id: 'th_amora',
      boyId: 'my_auth_id',
      girlId: 'mock_amora',
      otherAuthId: 'mock_amora',
      lastMessagePreview: 'Welcome to Amora!',
      lastMessageAt: DateTime.now().subtract(const Duration(minutes: 10)),
      unread: 0,
    ),
  ];

  @override
  Future<String> displayNameFor(String authId) async {
    if (authId == 'mock_maya') return 'Maya';
    return ChatRepository.nameFor(authId);
  }
}

class _FolderTestProfileRepo extends Fake implements ProfileRepository {
  @override
  void addListener(void Function(models.Document?) listener) {}

  @override
  void removeListener(void Function(models.Document?) listener) {}

  @override
  models.Document? peekMine() => null;

  @override
  Future<models.Document?> loadMyProfile({bool force = false}) async => null;

  @override
  Future<models.Document?> profileFor(String authId) async => null;

  @override
  Future<({DateTime? lastActiveAt, String? presenceStatus})> presenceFor(
    String authId,
  ) async => (lastActiveAt: null, presenceStatus: 'online');
}

class _FolderTestSocialRepo extends Fake implements SocialRepository {
  @override
  String avatarUrl(String? fileId) => '';
}

class _FolderTestWalletRepo extends Fake implements WalletRepository {
  @override
  Future<WalletState> loadWallet() async => WalletState(
    coinBalance: 250,
    earningsCoins: 0,
    lifetimeSpent: 0,
    lifetimeEarned: 0,
  );

  @override
  Future<List<CoinPackage>> listPackages({bool force = false}) async => [];
}

class _FolderTestLiveRepo extends Fake implements LiveRepository {
  @override
  Future<({List<LiveRoom> rooms, String? nextCursor})> listRooms({
    String scope = 'explore',
    double? lat,
    double? lng,
    int limit = 4,
    String? cursor,
  }) async => (rooms: <LiveRoom>[], nextCursor: null);
}

class _FolderTestCallsRepo extends Fake implements CallsRepository {
  @override
  Future<List<CallHistoryItem>> loadHistory({int limit = 12}) async => [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ChatRepository.registerChatPeer(
      authId: 'mock_maya',
      displayName: 'Maya',
      isOnline: true,
    );

    for (final unregister in [
      () {
        if (sl.isRegistered<ChatRepository>()) sl.unregister<ChatRepository>();
      },
      () {
        if (sl.isRegistered<ProfileRepository>()) {
          sl.unregister<ProfileRepository>();
        }
      },
      () {
        if (sl.isRegistered<SocialRepository>()) {
          sl.unregister<SocialRepository>();
        }
      },
      () {
        if (sl.isRegistered<WalletRepository>()) {
          sl.unregister<WalletRepository>();
        }
      },
      () {
        if (sl.isRegistered<LiveRepository>()) sl.unregister<LiveRepository>();
      },
      () {
        if (sl.isRegistered<CallsRepository>()) {
          sl.unregister<CallsRepository>();
        }
      },
    ]) {
      unregister();
    }

    sl.registerSingleton<ChatRepository>(_FolderTestChatRepo());
    sl.registerSingleton<ProfileRepository>(_FolderTestProfileRepo());
    sl.registerSingleton<SocialRepository>(_FolderTestSocialRepo());
    sl.registerSingleton<WalletRepository>(_FolderTestWalletRepo());
    sl.registerSingleton<LiveRepository>(_FolderTestLiveRepo());
    sl.registerSingleton<CallsRepository>(_FolderTestCallsRepo());
  });

  Widget wrap(Widget child, {Key? key}) {
    return ProviderScope(
      key: key,
      child: MaterialApp(theme: buildLightTheme(), home: child),
    );
  }

  test(
    'ChatFoldersNotifier persists folders and manages members cleanly',
    () async {
      final notifier = ChatFoldersNotifier();
      final vip = notifier.addFolder('VIP', ['creator_alice', 'creator_alice']);
      expect(vip.name, 'VIP');
      expect(vip.chatUserIds, ['creator_alice']);

      notifier.addMembersToFolder(vip.id, ['mock_maya', 'creator_alice']);
      expect(notifier.state.single.chatUserIds, ['creator_alice', 'mock_maya']);

      notifier.renameFolder(vip.id, 'Besties');
      expect(notifier.state.single.name, 'Besties');

      notifier.removeMemberFromFolder(vip.id, 'creator_alice');
      expect(notifier.state.single.chatUserIds, ['mock_maya']);

      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Reload in a fresh notifier backed by the same SharedPreferences store.
      final reloaded = ChatFoldersNotifier();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(reloaded.state.length, 1);
      expect(reloaded.state.single.name, 'Besties');
      expect(reloaded.state.single.chatUserIds, ['mock_maya']);

      reloaded.removeFolder(vip.id);
      expect(reloaded.state, isEmpty);
    },
  );

  test(
    'loadFolderSelectableUsers combines existing chats and creators once each',
    () async {
      final items = await loadFolderSelectableUsers(_FolderTestChatRepo());
      final ids = items.map((e) => e.id).toList();
      expect(ids.toSet().length, ids.length);
      expect(ids, isNot(contains('mock_amora')));
      expect(
        ids,
        containsAll([
          'mock_maya',
          'creator_nicole',
          'creator_alice',
          'creator_bob',
        ]),
      );
    },
  );

  testWidgets(
    'New Message -> New Folder -> Create New List returns to Chat with created folder open and lets user add others',
    (tester) async {
      await tester.pumpWidget(wrap(const HistoryScreen()));
      await tester.pumpAndSettle();

      // Open New Message screen from Chat header pen icon
      await tester.tap(find.byIcon(LucideIcons.squarePen));
      await tester.pumpAndSettle();
      expect(find.text('New Message'), findsOneWidget);

      // Tap New Folder -> opens Create New List screen
      await tester.tap(find.text('New Folder'));
      await tester.pumpAndSettle();
      expect(find.text('Create New List'), findsWidgets);

      // Enter list name
      await tester.enterText(find.byType(TextField).first, 'VIP');
      await tester.pump();
      expect(find.text('3/12'), findsOneWidget);

      // Tap + Add Chats and pick an existing chat (Maya) and a creator (Alice)
      await tester.tap(find.text('Add Chats'));
      await tester.pumpAndSettle();
      expect(find.text('Select Chats'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(ListTile), matching: find.text('Amora')),
        findsNothing,
      );

      await tester.tap(
        find.descendant(of: find.byType(ListTile), matching: find.text('Maya')),
      );
      await tester.pump();
      final aliceInSheet = find.text('Alice');
      await tester.scrollUntilVisible(
        aliceInSheet,
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(aliceInSheet);
      await tester.pump();

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Create the new list -> returns cleanly to Chat with VIP pill created & selected
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create New List'));
      await tester.pumpAndSettle();

      expect(find.text('All Chats'), findsOneWidget);
      expect(find.text('VIP'), findsOneWidget);
      final allChatsDeco = tester
          .widget<Container>(
            find.ancestor(
              of: find.text('All Chats'),
              matching: find.byType(Container),
            ).first,
          )
          .decoration as BoxDecoration;
      final vipDeco = tester
          .widget<Container>(
            find.ancestor(
              of: find.text('VIP'),
              matching: find.byType(Container),
            ).first,
          )
          .decoration as BoxDecoration;
      expect(allChatsDeco.border, isNull);
      expect(allChatsDeco.color, isNotNull);
      expect(vipDeco.border, isNull);
      expect(vipDeco.gradient, isNotNull);
      expect(find.text('VIP · 2 people'), findsOneWidget);
      expect(find.text('Maya'), findsOneWidget);
      expect(find.text('Alice'), findsOneWidget);

      // Add another user (Bob) into the already-created VIP folder from Chat
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Add to "VIP"'), findsOneWidget);
      // Amora and already-added members (Maya, Alice) must not appear in Add to "VIP"
      expect(
        find.descendant(of: find.byType(ListTile), matching: find.text('Amora')),
        findsNothing,
      );
      expect(
        find.descendant(of: find.byType(ListTile), matching: find.text('Maya')),
        findsNothing,
      );
      expect(
        find.descendant(of: find.byType(ListTile), matching: find.text('Alice')),
        findsNothing,
      );

      final bobInSheet = find.text('Bob');
      await tester.scrollUntilVisible(
        bobInSheet,
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(bobInSheet);
      await tester.pump();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('VIP · 3 people'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
    },
  );

  testWidgets(
    'New Message displays created folders and opens ChatFolderDetailScreen to add/remove/delete',
    (tester) async {
      await tester.pumpWidget(wrap(const NewMessageScreen()));
      await tester.pumpAndSettle();

      // Tap New Folder and create an empty folder "Friends"
      await tester.tap(find.text('New Folder'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Friends');
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create New List'));
      await tester.pumpAndSettle();

      // Since NewMessageScreen is root here, it stays open and displays Folders
      expect(find.text('Folders'), findsOneWidget);
      expect(find.text('Friends'), findsOneWidget);
      expect(find.text('No people added yet'), findsOneWidget);

      // Add Maya via the Add button on the folder row in NewMessageScreen
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: find.byType(ListTile), matching: find.text('Maya')),
      );
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('1 person'), findsOneWidget);

      // Open folder detail page and verify top 3-dot and "Add others to folder" are absent
      await tester.tap(find.text('Friends'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatFolderDetailScreen), findsOneWidget);
      expect(find.byIcon(Icons.more_horiz), findsNothing);
      expect(find.text('Add others to folder'), findsNothing);
      expect(find.text('Maya'), findsOneWidget);

      // Remove Maya from detail page -> shows centered empty state with no extra buttons
      await tester.tap(find.byTooltip('Remove from folder'));
      await tester.pumpAndSettle();
      expect(find.text('No one in "Friends" yet'), findsOneWidget);
      expect(find.text('Add People'), findsNothing);
    },
  );

  testWidgets(
    'Empty folder screen centers content responsively, hides bottom Add People button, and hides horizontal online row outside All Chats',
    (tester) async {
      for (final surfaceSize in const [
        Size(320, 568),
        Size(412, 915),
        Size(800, 600),
      ]) {
        tester.view.physicalSize = surfaceSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({});
        await tester.pumpWidget(
          wrap(const HistoryScreen(), key: ValueKey(surfaceSize)),
        );
        await tester.pumpAndSettle();

        // On All Chats, online user Maya appears twice (horizontal strip + thread row).
        expect(find.text('Maya'), findsNWidgets(2));

        // Create empty folder "test" via New Message -> New Folder -> Create New List
        await tester.tap(find.byIcon(LucideIcons.squarePen));
        await tester.pumpAndSettle();
        await tester.tap(find.text('New Folder'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'test');
        await tester.pump();
        await tester.tap(
          find.widgetWithText(ElevatedButton, 'Create New List'),
        );
        await tester.pumpAndSettle();

        // Empty folder view renders centered, without duplicate bottom Add People button
        final emptyTitle = find.text('No one in "test" yet');
        expect(emptyTitle, findsOneWidget);
        expect(find.text('Add'), findsOneWidget);
        expect(find.text('Add People'), findsNothing);

        final titleCenter = tester.getCenter(emptyTitle);
        expect((titleCenter.dx - surfaceSize.width / 2).abs(), lessThan(8));
        expect(titleCenter.dy, greaterThan(surfaceSize.height * 0.28));
        expect(titleCenter.dy, lessThan(surfaceSize.height * 0.72));

        // Horizontal online strip must not render in custom folder "test"
        expect(find.text('Maya'), findsNothing);

        // Switching back to All Chats restores horizontal online strip
        await tester.tap(find.text('All Chats'));
        await tester.pumpAndSettle();
        expect(find.text('Maya'), findsNWidgets(2));
      }
    },
  );

  testWidgets(
    'Populated custom folder hides horizontal online chat list while keeping folder chat rows',
    (tester) async {
      await tester.pumpWidget(wrap(const HistoryScreen()));
      await tester.pumpAndSettle();

      // All Chats shows Maya in horizontal carousel + conversation row
      expect(find.text('Maya'), findsNWidgets(2));

      await tester.tap(find.byIcon(LucideIcons.squarePen));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Folder'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Close');
      await tester.pump();
      await tester.tap(find.text('Add Chats'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: find.byType(ListTile), matching: find.text('Maya')),
      );
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create New List'));
      await tester.pumpAndSettle();

      // Inside custom folder "Close", only the single conversation row renders (no horizontal carousel)
      expect(find.text('Close · 1 person'), findsOneWidget);
      expect(find.text('Maya'), findsOneWidget);
    },
  );

  testWidgets(
    'Folder manage menu handles rename, search-picker add, manage detail, and delete cleanly without InheritedElement lifecycle assertions',
    (tester) async {
      await tester.pumpWidget(wrap(const HistoryScreen()));
      await tester.pumpAndSettle();

      // Create empty folder "test"
      await tester.tap(find.byIcon(LucideIcons.squarePen));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Folder'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'test');
      await tester.pump();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Create New List'));
      await tester.pumpAndSettle();

      expect(find.text('No one in "test" yet'), findsOneWidget);

      // 1. Open 3-dot manage menu -> verify "Add others to folder" is absent, then Rename list
      await tester.tap(find.byTooltip('Manage folder'));
      await tester.pumpAndSettle();
      expect(find.text('Add others to folder'), findsNothing);
      expect(find.text('Manage members'), findsOneWidget);
      await tester.tap(find.text('Rename list'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Renamed');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Renamed'), findsOneWidget);
      expect(find.text('No one in "Renamed" yet'), findsOneWidget);

      // 2. Open top Add button -> verify search input alignment/decoration + search + clear + Save
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Add to "Renamed"'), findsOneWidget);

      final searchField = tester.widget<TextField>(find.byType(TextField).last);
      expect(searchField.decoration?.filled, isFalse);
      expect(searchField.decoration?.border, InputBorder.none);
      expect(searchField.decoration?.enabledBorder, InputBorder.none);
      expect(searchField.decoration?.focusedBorder, InputBorder.none);
      expect(searchField.decoration?.isCollapsed, isTrue);

      await tester.enterText(find.byType(TextField).last, 'zzzz');
      await tester.pumpAndSettle();
      expect(
        find.text('No chats or creators found for "zzzz"'),
        findsOneWidget,
      );

      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).last, 'Maya');
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: find.byType(ListTile), matching: find.text('Maya')),
      );
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Renamed · 1 person'), findsOneWidget);

    // Re-opening Add must not include already-added Maya or Amora
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(ListTile), matching: find.text('Maya')),
      findsNothing,
    );
    expect(
      find.descendant(of: find.byType(ListTile), matching: find.text('Amora')),
      findsNothing,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

      // 3. Open Manage members from 3-dot menu -> verify detail screen has no 3-dot or Add others row
      await tester.tap(find.byTooltip('Manage folder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manage members'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatFolderDetailScreen), findsOneWidget);
      expect(find.byIcon(Icons.more_horiz), findsNothing);
      expect(find.text('Add others to folder'), findsNothing);
      expect(find.text('Maya'), findsOneWidget);

      // Back to Chat, then delete folder via 3-dot menu
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Manage folder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete folder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Renamed'), findsNothing);
      expect(find.text('Maya'), findsNWidgets(2));
    },
  );
}
