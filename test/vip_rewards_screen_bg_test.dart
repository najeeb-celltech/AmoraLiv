import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:amoraliv/features/profile/presentation/vip_rewards_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const expectedTierBgAssets = <String, String>{
    'Rookie': 'assets/images/vip_bg_rookie.png',
    'Bronze': 'assets/images/vip_bg_bronze.png',
    'Silver': 'assets/images/vip_bg_silver.png',
    'Royal Gold': 'assets/images/vip_bg_royal_gold.png',
    'Imperial Platinum': 'assets/images/vip_bg_imperial_platinum.png',
    'Diamond': 'assets/images/vip_bg_diamond.png',
    'Amora Black': 'assets/images/vip_bg_amora_black.png',
  };

  Future<void> verifyAllTierBackgrounds(
    WidgetTester tester, {
    required Brightness brightness,
  }) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: brightness),
        home: const VipRewardsScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final pageViewFinder = find.byType(PageView);
    expect(pageViewFinder, findsOneWidget);
    final PageView pageView = tester.widget<PageView>(pageViewFinder);
    final PageController controller = pageView.controller!;

    for (int i = 0; i < expectedTierBgAssets.length; i++) {
      final tierName = expectedTierBgAssets.keys.elementAt(i);
      final expectedAsset = expectedTierBgAssets[tierName]!;

      controller.jumpToPage(i);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final bgImageFinder = find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == expectedAsset,
      );
      expect(
        bgImageFinder,
        findsOneWidget,
        reason: 'Expected background $expectedAsset for $tierName ($brightness)',
      );

      // Verify image box stays strictly pinned at top with consistent AspectRatio(1.5) -> zero fluctuation
      final AspectRatio box = tester.widget<AspectRatio>(
        find.ancestor(
          of: bgImageFinder,
          matching: find.byType(AspectRatio),
        ).first,
      );
      expect(box.aspectRatio, equals(1.5));

      final Image img = tester.widget<Image>(bgImageFinder);
      expect(img.gaplessPlayback, isTrue);
      expect(img.alignment, equals(Alignment.topCenter));
    }

    // Verify mid-swipe crossfade between adjacent tiers renders cleanly without errors
    for (double p in [0.5, 1.5, 2.5, 3.5, 4.5, 5.5]) {
      controller.jumpTo(p * controller.position.viewportDimension);
      await tester.pump();
    }

    expect(tester.takeException(), isNull);
  }

  testWidgets(
    'Badges page renders matching top background for all 7 VIP tiers in Light Mode without errors',
    (tester) async {
      await verifyAllTierBackgrounds(tester, brightness: Brightness.light);
    },
  );

  testWidgets(
    'Badges page renders matching top background for all 7 VIP tiers in Dark Mode without errors',
    (tester) async {
      await verifyAllTierBackgrounds(tester, brightness: Brightness.dark);
    },
  );
}
