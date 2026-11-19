import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:amoraliv/core/widgets/amoraliv_widgets.dart';
import 'package:amoraliv/features/chat/presentation/chat_requests_screen.dart';
import 'package:amoraliv/features/profile/presentation/amora_cards_screen.dart';
import 'package:amoraliv/features/profile/presentation/dark_mode_screen.dart';
import 'package:amoraliv/features/profile/presentation/gifts_collection_screen.dart';
import 'package:amoraliv/features/profile/presentation/privacy_screen.dart';
import 'package:amoraliv/features/profile/presentation/settings_screen.dart';
import 'package:amoraliv/features/profile/presentation/top_gifters_screen.dart';

void main() {
  testWidgets(
      'AmoraLivBackButton uses Icons.arrow_back_ios_new_rounded on Android and iOS',
      (tester) async {
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      var pressed = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme().copyWith(platform: platform),
          home: Scaffold(
            appBar: AppBar(
              leading: AmoraLivBackButton(onPressed: () => pressed = true),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsNothing);
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      expect(pressed, isTrue);
    }
  });

  testWidgets('Theme BackButton builder renders Icons.arrow_back_ios_new_rounded',
      (tester) async {
    for (final theme in [buildLightTheme(), buildDarkTheme()]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            appBar: AppBar(leading: const BackButton()),
          ),
        ),
      );
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back), findsNothing);
    }
  });

  testWidgets(
      'Updated screens render unified Icons.arrow_back_ios_new_rounded back icon',
      (tester) async {
    final screens = <Widget>[
      const SettingsScreen(),
      const PrivacyScreen(),
      const DarkModeScreen(),
      const AmoraCardsScreen(),
      const GiftsCollectionScreen(),
      const TopGiftersScreen(),
      const ChatRequestsScreen(),
    ];

    for (final screen in screens) {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildLightTheme(),
            home: screen,
          ),
        ),
      );
      await tester.pump();
      expect(
        find.byIcon(Icons.arrow_back_ios_new_rounded),
        findsOneWidget,
        reason: 'Expected < back icon on ${screen.runtimeType}',
      );
      expect(
        find.byIcon(Icons.arrow_back),
        findsNothing,
        reason: 'Unexpected legacy arrow_back on ${screen.runtimeType}',
      );
    }
  });
}
