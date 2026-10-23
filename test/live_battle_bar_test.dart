import 'package:amoraliv/features/live/presentation/live_battle_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('LiveBattleBar renders battle time pill just above the battle line', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LiveBattleBar(
            leftUserId: 'u1',
            leftDisplayName: 'Host',
            leftScore: 250,
            rightUserId: 'u2',
            rightDisplayName: 'Opponent',
            rightScore: 180,
            battleTime: '04:45',
          ),
        ),
      ),
    );

    // Verify battle time text is found
    expect(find.text('04:45'), findsOneWidget);

    // Verify clock icon is rendered inside the pill
    expect(find.byIcon(Icons.access_time_rounded), findsOneWidget);

    // Verify coin scores are rendered
    expect(find.text('250'), findsOneWidget);
    expect(find.text('180'), findsOneWidget);
  });

  testWidgets('LiveBattleBar renders 100 vs 200 coins', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LiveBattleBar(
            leftUserId: 'u1',
            leftDisplayName: 'Host',
            leftScore: 100,
            rightUserId: 'u2',
            rightDisplayName: 'Opponent',
            rightScore: 200,
            battleTime: '05:00',
          ),
        ),
      ),
    );

    expect(find.text('100'), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
    expect(find.text('05:00'), findsOneWidget);
  });
}
