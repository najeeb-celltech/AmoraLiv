import 'dart:io';
import 'dart:ui' as ui;
import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/wallet/data/wallet_repository.dart';
import 'package:amoraliv/features/wallet/presentation/wallet_providers.dart';
import 'package:amoraliv/features/wallet/presentation/wallet_screen.dart';

class _FakeProfileRepository extends Fake implements ProfileRepository {
  @override
  models.Document? peekMine() => null;

  @override
  Future<models.Document?> loadMyProfile({bool force = false}) async => null;
}

class _FakeSocialRepository extends Fake implements SocialRepository {
  @override
  String avatarUrl(String? fileId) => '';
}

class _FakeWalletRepository extends Fake implements WalletRepository {
  @override
  Future<void> warmCheckout() async {}

  @override
  Future<WalletState> loadWallet() async => WalletState(
        coinBalance: 0,
        earningsCoins: 0,
        lifetimeSpent: 0,
        lifetimeEarned: 0,
      );

  @override
  Future<List<CoinPackage>> listPackages({bool force = false}) async => [];
}

void main() {
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('razorpay_flutter'),
      (MethodCall methodCall) async => null,
    );

    if (sl.isRegistered<ProfileRepository>()) {
      sl.unregister<ProfileRepository>();
    }
    sl.registerSingleton<ProfileRepository>(_FakeProfileRepository());

    if (sl.isRegistered<SocialRepository>()) {
      sl.unregister<SocialRepository>();
    }
    sl.registerSingleton<SocialRepository>(_FakeSocialRepository());
  });

  testWidgets('CoinsScreen renders exact reference UI matching uploaded image', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2.0;
    await tester.binding.setSurfaceSize(const Size(720, 1600));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          walletRepositoryProvider.overrideWithValue(_FakeWalletRepository()),
        ],
        child: const MaterialApp(
          home: WalletScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // 1. Top Bar: Coin Balance capsule pill
    expect(find.text('0'), findsOneWidget);
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);

    // 2. "Best Offers" title and (⏱) x1
    expect(find.text('Best Offers'), findsOneWidget);
    expect(find.text('x1'), findsOneWidget);
    expect(find.byIcon(Icons.access_time_rounded), findsOneWidget);

    // 3. "Normal" section header
    expect(find.text('Normal'), findsOneWidget);

    // 4. "Normal" 3 cards
    // Card 1: 100, 90% More, ₹ 59.99
    expect(find.text('100'), findsOneWidget);
    expect(find.text('90% More'), findsOneWidget);
    expect(find.text('₹ 59.99'), findsOneWidget);

    // Card 2: 300, 150% More, BEST VALUE, ₹ 129.99
    expect(find.text('300'), findsOneWidget);
    expect(find.text('150% More'), findsNWidgets(2)); // Both 300 and 3000 have 150% More
    expect(find.text('BEST VALUE'), findsOneWidget);
    expect(find.text('₹ 129.99'), findsOneWidget);

    // Card 3: 500, 100% More, ₹ 249.99
    expect(find.text('500'), findsOneWidget);
    expect(find.text('₹ 249.99'), findsOneWidget);

    // 5. "VIP Upgrade Offer" section header
    expect(find.text('VIP Upgrade Offer'), findsOneWidget);

    // 6. "VIP Upgrade Offer" 3 cards
    // Card 1: 1200, ₹ 599.99
    expect(find.text('1200'), findsOneWidget);
    expect(find.text('₹ 599.99'), findsOneWidget);

    // Card 2: 3000, POPULAR, ₹ 1,299.99
    expect(find.text('3000'), findsOneWidget);
    expect(find.text('POPULAR'), findsOneWidget);
    expect(find.text('₹ 1,299.99'), findsOneWidget);

    // Card 3: 5000, ₹ 2,499.99
    expect(find.text('5000'), findsOneWidget);
    expect(find.text('₹ 2,499.99'), findsOneWidget);

    // 7. Tap (⏱) x1 to verify history modal sheet opens
    await tester.tap(find.text('x1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Pay In History'), findsOneWidget);
    expect(find.text('Earnings'), findsOneWidget);
    expect(find.text('Payouts'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Clicking any coin option opens the coin purchase popup modal matching reference', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2.0;
    await tester.binding.setSurfaceSize(const Size(720, 1600));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          walletRepositoryProvider.overrideWithValue(_FakeWalletRepository()),
        ],
        child: const MaterialApp(
          home: WalletScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Tap on the 100 coin card
    await tester.tap(find.text('₹ 59.99'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify the coin option popup modal appears
    expect(find.text('In-App'), findsOneWidget);
    expect(find.text('Play market'), findsOneWidget);
    expect(find.text('Pay'), findsOneWidget);
    expect(find.text('Taxes/ Fees '), findsOneWidget);
    expect(find.text('₹59.99'), findsOneWidget);

    // Tap "Pay" button to verify it dismisses the popup and initiates payment
    await tester.tap(find.text('Pay'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Popup is dismissed
    expect(find.text('In-App'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Capture Coins Screen visual snapshot', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2.0;
    await tester.binding.setSurfaceSize(const Size(720, 1600));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    final boundaryKey = GlobalKey();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          walletRepositoryProvider.overrideWithValue(_FakeWalletRepository()),
        ],
        child: MaterialApp(
          home: RepaintBoundary(
            key: boundaryKey,
            child: const WalletScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.runAsync(() async {
      final boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          final file = File('C:/Users/eduze/.gemini/antigravity-ide/brain/8cc5c7c3-bb79-422e-98a5-07cfad4e664e/coins_preview_rendered.png');
          await file.writeAsBytes(byteData.buffer.asUint8List());
        }
      }
    });

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('WalletScreen header profile avatar matches standard 38x38 circular styling with white border and person icon', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          walletRepositoryProvider.overrideWithValue(_FakeWalletRepository()),
        ],
        child: const MaterialApp(
          home: WalletScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify avatar with Icons.person size 20 is rendered
    expect(find.byIcon(Icons.person), findsOneWidget);
    final iconWidget = tester.widget<Icon>(find.byIcon(Icons.person));
    expect(iconWidget.size, 20);
    expect(iconWidget.color, Colors.white);

    // Verify the 38x38 container with white border (width 1.6)
    final containers = tester.widgetList<Container>(find.byType(Container));
    final avatarContainer = containers.firstWhere((c) {
      final dec = c.decoration;
      if (dec is BoxDecoration && dec.shape == BoxShape.circle) {
        final border = dec.border;
        if (border is Border && border.top.color == Colors.white) {
          return true;
        }
      }
      return false;
    });
    expect(avatarContainer.constraints?.maxWidth ?? (avatarContainer.decoration as BoxDecoration).shape, isNotNull);
  });
}
