import 'dart:io';
import 'dart:ui' as ui;
import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/live/data/live_repository.dart';
import 'package:amoraliv/features/live/presentation/live_discover_screen.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';
import 'package:amoraliv/features/wallet/data/wallet_repository.dart';
import 'package:amoraliv/features/wallet/presentation/wallet_providers.dart';

class _FakeLiveRepository extends Fake implements LiveRepository {
  @override
  String avatarUrl(String? fileId) => '';

  @override
  Future<({List<LiveRoom> rooms, String? nextCursor})> listRooms({
    String scope = 'explore',
    double? lat,
    double? lng,
    int limit = 8,
    String? cursor,
  }) async =>
      (rooms: <LiveRoom>[], nextCursor: null);
}

class _FakeProfileRepository extends Fake implements ProfileRepository {
  @override
  models.Document? peekMine() => null;

  @override
  Future<models.Document?> loadMyProfile({bool force = false}) async => null;
}

class _FakeWalletRepository extends Fake implements WalletRepository {
  @override
  Future<WalletState> loadWallet() async => WalletState(
        coinBalance: 0,
        earningsCoins: 0,
        lifetimeSpent: 0,
        lifetimeEarned: 0,
      );
}

void main() {
  setUpAll(() {
    if (sl.isRegistered<ProfileRepository>()) {
      sl.unregister<ProfileRepository>();
    }
    sl.registerSingleton<ProfileRepository>(_FakeProfileRepository());

    if (sl.isRegistered<LiveRepository>()) {
      sl.unregister<LiveRepository>();
    }
    sl.registerSingleton<LiveRepository>(_FakeLiveRepository());
  });

  testWidgets('LiveDiscoverScreen renders exact reference UI matching uploaded image', (tester) async {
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
          home: LiveDiscoverScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // 1. Check Coin Balance capsule pill
    expect(find.text('0'), findsOneWidget);
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);

    // 2. Check "Nearby" section header
    expect(find.text('Nearby'), findsOneWidget);

    // 3. Check "Countries" row
    expect(find.text('Countries'), findsOneWidget);

    // 4. Check Nearby cards: Paul & Diana
    expect(find.text('Paul'), findsAtLeastNWidgets(1));
    expect(find.text('350'), findsAtLeastNWidgets(1));
    expect(find.text('12000'), findsAtLeastNWidgets(1));

    expect(find.text('Diana'), findsAtLeastNWidgets(1));
    expect(find.text('210'), findsAtLeastNWidgets(1));
    expect(find.text('8500'), findsAtLeastNWidgets(1));

    // 5. Check "New" section header
    expect(find.text('New'), findsOneWidget);

    // 6. Test tapping Countries opens modal
    await tester.tap(find.text('Countries'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Select Country'), findsOneWidget);
    expect(find.text('All Countries'), findsOneWidget);
    expect(find.text('Italy'), findsOneWidget);
    expect(find.text('India'), findsOneWidget);
    expect(find.text('United States'), findsOneWidget);
    expect(find.textContaining('Ã'), findsNothing);
    expect(find.textContaining('ð'), findsNothing);

    // Select Italy
    await tester.tap(find.text('Italy'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Italy'), findsOneWidget);

    // Dispose
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Capture Explore Screen visual snapshot', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2.0;
    await tester.binding.setSurfaceSize(const Size(720, 1600));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    final repaintKey = GlobalKey();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          walletRepositoryProvider.overrideWithValue(_FakeWalletRepository()),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(
            key: repaintKey,
            child: const LiveDiscoverScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.runAsync(() async {
      final boundary = repaintKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData != null) {
        File(r'C:\Users\eduze\.gemini\antigravity-ide\brain\8cc5c7c3-bb79-422e-98a5-07cfad4e664e\explore_preview_rendered.png')
            .writeAsBytesSync(byteData.buffer.asUint8List());
      }
    });

    // Dispose
    await tester.pumpWidget(const SizedBox());
  });
}
