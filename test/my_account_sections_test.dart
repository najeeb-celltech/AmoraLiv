import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amoraliv/core/appwrite/appwrite_service.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/commerce/presentation/apply_reseller_screen.dart';
import 'package:amoraliv/features/profile/presentation/edit_profile_screen.dart';
import 'package:amoraliv/features/profile/presentation/settings_screen.dart';
import 'package:amoraliv/features/wallet/data/wallet_repository.dart';
import 'package:amoraliv/features/wallet/presentation/wallet_providers.dart';
import 'package:amoraliv/features/wallet/presentation/wallet_screen.dart';

class _FakeWalletRepository extends Fake implements WalletRepository {
  @override
  Future<WalletState> loadWallet({bool force = false}) async => WalletState(
        coinBalance: 5000,
        earningsCoins: 1200,
        lifetimeSpent: 3000,
        lifetimeEarned: 8000,
      );

  Future<List<CoinPackage>> loadCoinPackages({bool force = false}) async => [];

  @override
  Future<void> warmCheckout() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (MethodCall methodCall) async => '.',
  );

  final dummyProfile = models.Document(
    $id: 'profile_123',
    $collectionId: 'profiles',
    $databaseId: 'default',
    $createdAt: '2026-01-01',
    $updatedAt: '2026-01-01',
    $permissions: [],
    data: {
      'authId': 'user_123',
      'displayName': 'Alex Rivera',
      'gender': 'Male',
      'bio': 'Exploring the world.',
      'avatarFileId': '',
    },
  );

  setUpAll(() {
    if (!sl.isRegistered<AppwriteService>()) {
      sl.registerSingleton<AppwriteService>(AppwriteService());
    }
  });

  testWidgets('WalletScreen renders hot-pink AppBar and theme elements', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(400, 900));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    final fakeWallet = _FakeWalletRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          walletRepositoryProvider.overrideWithValue(fakeWallet),
        ],
        child: const MaterialApp(
          home: WalletScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Wallet'), findsOneWidget);
    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(appBar.backgroundColor, const Color(0xFFFF3E6C));
    expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
    expect(find.text('Buy'), findsOneWidget);
    expect(find.text('Earn'), findsOneWidget);
  });

  testWidgets('SettingsScreen renders hot-pink AppBar and theme elements', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(400, 900));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: SettingsScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Settings'), findsOneWidget);
    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(appBar.backgroundColor, const Color(0xFFFF3E6C));
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Legal & Support'), findsOneWidget);
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('EditProfileScreen renders header and reference components', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(400, 900));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: EditProfileScreen(profile: dummyProfile),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Upload'), findsOneWidget);
    expect(find.text('Generate'), findsOneWidget);
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('About Me'), findsOneWidget);
    expect(find.text('Nickname'), findsOneWidget);
    expect(find.text('Gender'), findsOneWidget);
  });

  testWidgets('ApplyResellerScreen renders hot-pink AppBar and submit button', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(400, 900));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: ApplyResellerScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Become a Seller'), findsOneWidget);
    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(appBar.backgroundColor, const Color(0xFFFF3E6C));
    expect(find.text('Submit Application'), findsOneWidget);
  });
}
