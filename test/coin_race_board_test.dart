import 'package:amoraliv/features/live/data/live_repository.dart';
import 'package:amoraliv/features/live/presentation/coin_race_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CoinRace _race({
  required String status,
  required List<CoinRacer> racers,
  String winnerId = '',
  String winnerName = '',
}) {
  final now = DateTime.now();
  return CoinRace(
    id: 'race1',
    status: status,
    startedAt: now.toIso8601String(),
    endsAt: now.add(const Duration(seconds: 66)).toIso8601String(),
    durationSec: 90,
    targetCoins: 500,
    startedBy: 'u1',
    startedByName: 'Jiss Anto',
    racers: racers,
    winnerId: winnerId,
    winnerName: winnerName,
  );
}

Future<void> _pumpBoard(WidgetTester tester, CoinRace race) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: Colors.black),
            SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: Row(
                      children: [
                        CoinRaceBoard(
                        race: race,
                        myUserId: 'u1',
                        onStage: true,
                        onJoin: () {},
                        onStartNew: () {},
                        onGiftRacer: (_) {},
                        onOpenProfile: (_) {},
                        ),
                      ],
                    ),
                  ),
                  const Expanded(child: SizedBox()),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  testWidgets('renders an active battle without layout or paint errors',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await _pumpBoard(
      tester,
      _race(
        status: 'active',
        racers: [
          CoinRacer(userId: 'u1', displayName: 'Jiss Anto', coins: 320),
          CoinRacer(userId: 'u2', displayName: 'Ananya Krishnan', coins: 145),
        ],
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('BATTLE'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Ananya Krishnan'), findsOneWidget);

    final size = tester.getSize(find.byType(CoinRaceBoard));
    final screenW = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    expect(size.width, closeTo(screenW * 0.70, 1));
    expect(size.height, lessThan(160));
    // Must sit on the left, not in the middle of the live stage.
    expect(tester.getTopLeft(find.byType(CoinRaceBoard)).dx, 12);
  });

  testWidgets('renders an ended battle with a winner and a new-battle button',
      (tester) async {
    await _pumpBoard(
      tester,
      _race(
        status: 'ended',
        winnerId: 'u2',
        winnerName: 'Ananya Krishnan',
        racers: [
          CoinRacer(userId: 'u1', displayName: 'Jiss Anto', coins: 320),
          CoinRacer(userId: 'u2', displayName: 'Ananya Krishnan', coins: 480),
        ],
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('WINNER'), findsOneWidget);
    expect(find.text('New battle'), findsOneWidget);
  });

  testWidgets('long names and a fourth battler do not overflow',
      (tester) async {
    await _pumpBoard(
      tester,
      _race(
        status: 'active',
        racers: [
          CoinRacer(
            userId: 'u1',
            displayName: 'Someone With A Very Long Display Name Indeed',
            coins: 9999,
          ),
          CoinRacer(userId: 'u2', displayName: 'B', coins: 500),
          CoinRacer(userId: 'u3', displayName: 'C', coins: 20),
          CoinRacer(userId: 'u4', displayName: 'D', coins: 5),
          CoinRacer(userId: 'u5', displayName: 'E', coins: 1),
        ],
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.textContaining('+1 more'), findsOneWidget);
  });
}
