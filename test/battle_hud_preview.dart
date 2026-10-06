import 'dart:io';

import 'package:amoraliv/features/live/data/live_repository.dart';
import 'package:amoraliv/features/live/presentation/coin_race_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renders the battle HUD to `test/goldens/battle_hud.png` so the design can be
/// reviewed without joining a live battle. Not picked up by `flutter test`;
/// run it on demand with:
///   flutter test test/battle_hud_preview.dart --update-goldens
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final family in const ['Outfit', 'DM Sans']) {
      final file = family == 'Outfit'
          ? 'assets/fonts/Outfit.ttf'
          : 'assets/fonts/DMSans.ttf';
      final loader = FontLoader(family)
        ..addFont(
          File(file).readAsBytes().then((b) => ByteData.sublistView(b)),
        );
      await loader.load();
    }
  });

  testWidgets('battle HUD preview', (tester) async {
    final now = DateTime.now();
    final race = CoinRace(
      id: 'race1',
      status: 'active',
      startedAt: now.toIso8601String(),
      endsAt: now.add(const Duration(seconds: 66)).toIso8601String(),
      durationSec: 90,
      targetCoins: 500,
      startedBy: 'u1',
      startedByName: 'Jiss Anto',
      racers: [
        CoinRacer(userId: 'u1', displayName: 'Jiss Anto', coins: 340),
        CoinRacer(userId: 'u2', displayName: 'Ananya Krishnan', coins: 215),
        CoinRacer(userId: 'u3', displayName: 'Rahul Menon', coins: 60),
      ],
      winnerId: '',
      winnerName: '',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'DM Sans'),
        home: Scaffold(
          backgroundColor: const Color(0xFF0B0A14),
          body: Center(
            child: RepaintBoundary(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: CoinRaceBoard(
                  race: race,
                  myUserId: 'u2',
                  onStage: true,
                  onJoin: () {},
                  onGiftRacer: (_) {},
                  onOpenProfile: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    await expectLater(
      find.byType(RepaintBoundary).first,
      matchesGoldenFile('goldens/battle_hud.png'),
    );
  });
}
