import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:amoraliv/core/widgets/amoraliv_shimmer.dart';
import 'package:amoraliv/features/earnings/presentation/add_withdrawal_method_screen.dart';
import 'package:amoraliv/features/earnings/presentation/get_money_screen.dart';
import 'package:amoraliv/features/profile/presentation/amora_cards_screen.dart';
import 'package:amoraliv/features/profile/presentation/dark_mode_screen.dart';
import 'package:amoraliv/features/profile/presentation/edit_profile_screen.dart';
import 'package:amoraliv/features/profile/presentation/gifts_collection_screen.dart';
import 'package:amoraliv/features/profile/presentation/partner_programs_screen.dart';
import 'package:amoraliv/features/profile/presentation/performance_stats_screen.dart';
import 'package:amoraliv/features/profile/presentation/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void _expectNeutralGrayOrBlack(Color color, String label) {
  expect(
    color.r,
    closeTo(color.g, 1e-6),
    reason: '$label must have zero color tint (r == g), got $color',
  );
  expect(
    color.g,
    closeTo(color.b, 1e-6),
    reason: '$label must have zero color tint (g == b), got $color',
  );
}

Widget _wrap(Widget child, {required ThemeMode mode}) {
  return ProviderScope(
    child: MaterialApp(
      key: ValueKey(mode),
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: mode,
      home: child,
    ),
  );
}

void main() {
  group('Pure Black Dark Mode Theme', () {
    test('AppColors dark tokens use pure black & neutral charcoal with zero tint', () {
      expect(AppColors.darkScaffold, const Color(0xFF000000));
      expect(AppColors.darkSurface, const Color(0xFF000000));
      expect(AppColors.darkCard, const Color(0xFF121212));
      expect(AppColors.darkInput, const Color(0xFF121212));
      expect(AppColors.darkBorder, const Color(0xFF262626));

      _expectNeutralGrayOrBlack(AppColors.darkScaffold, 'darkScaffold');
      _expectNeutralGrayOrBlack(AppColors.darkSurface, 'darkSurface');
      _expectNeutralGrayOrBlack(AppColors.darkCard, 'darkCard');
      _expectNeutralGrayOrBlack(AppColors.darkInput, 'darkInput');
      _expectNeutralGrayOrBlack(AppColors.darkBorder, 'darkBorder');
    });

    test('buildDarkTheme uses pure black backgrounds and #121212 elevated surfaces', () {
      final dark = buildDarkTheme();
      final scheme = dark.colorScheme;
      final vox = dark.extension<AmoraLivColors>()!;

      // Page and bar backgrounds -> pure #000000
      expect(dark.scaffoldBackgroundColor, Colors.black);
      expect(dark.canvasColor, Colors.black);
      expect(dark.appBarTheme.backgroundColor, Colors.black);
      expect(dark.bottomNavigationBarTheme.backgroundColor, Colors.black);
      expect(dark.drawerTheme.backgroundColor, Colors.black);
      expect(dark.navigationBarTheme.backgroundColor, Colors.black);
      expect(scheme.surface, Colors.black);
      expect(scheme.surfaceDim, Colors.black);
      expect(scheme.surfaceContainerLowest, Colors.black);

      // Cards, sheets, dialogs, menus, inputs -> #121212 neutral charcoal
      expect(dark.cardColor, const Color(0xFF121212));
      expect(dark.cardTheme.color, const Color(0xFF121212));
      expect(dark.bottomSheetTheme.backgroundColor, const Color(0xFF121212));
      expect(dark.bottomSheetTheme.modalBackgroundColor, const Color(0xFF121212));
      expect(dark.dialogTheme.backgroundColor, const Color(0xFF121212));
      expect(dark.popupMenuTheme.color, const Color(0xFF121212));
      expect(dark.inputDecorationTheme.fillColor, const Color(0xFF121212));
      expect(vox.card, const Color(0xFF121212));
      expect(vox.inputFill, const Color(0xFF121212));
      expect(vox.border, const Color(0xFF262626));

      // Material 3 surface containers have zero purple seed tint
      expect(scheme.surfaceTint, Colors.transparent);
      _expectNeutralGrayOrBlack(scheme.surface, 'scheme.surface');
      _expectNeutralGrayOrBlack(scheme.surfaceDim, 'scheme.surfaceDim');
      _expectNeutralGrayOrBlack(scheme.surfaceBright, 'scheme.surfaceBright');
      _expectNeutralGrayOrBlack(scheme.surfaceContainerLowest, 'surfaceContainerLowest');
      _expectNeutralGrayOrBlack(scheme.surfaceContainerLow, 'surfaceContainerLow');
      _expectNeutralGrayOrBlack(scheme.surfaceContainer, 'surfaceContainer');
      _expectNeutralGrayOrBlack(scheme.surfaceContainerHigh, 'surfaceContainerHigh');
      _expectNeutralGrayOrBlack(scheme.surfaceContainerHighest, 'surfaceContainerHighest');
      _expectNeutralGrayOrBlack(scheme.outline, 'scheme.outline');
      _expectNeutralGrayOrBlack(scheme.outlineVariant, 'scheme.outlineVariant');
    });

    test('buildLightTheme remains completely unchanged', () {
      final light = buildLightTheme();
      final vox = light.extension<AmoraLivColors>()!;

      expect(light.brightness, Brightness.light);
      expect(light.scaffoldBackgroundColor, Colors.white);
      expect(light.colorScheme.surface, Colors.white);
      expect(light.appBarTheme.backgroundColor, Colors.white);
      expect(light.cardTheme.color, Colors.white);
      expect(light.bottomNavigationBarTheme.backgroundColor, Colors.white);
      expect(vox.card, Colors.white);
      expect(vox.inputFill, AppColors.inputFill);
      expect(vox.border, AppColors.borderLight);
      expect(vox.ink, AppColors.brandDark);
    });

    testWidgets('AmoraLivShimmer uses neutral dark colors in dark mode and unchanged light colors', (tester) async {
      late Color darkBase;
      late Color darkHighlight;
      late Color lightBase;
      late Color lightHighlight;

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) {
              darkBase = AmoraLivShimmer.base(context);
              darkHighlight = AmoraLivShimmer.highlight(context);
              return const SizedBox.shrink();
            },
          ),
          mode: ThemeMode.dark,
        ),
      );

      expect(darkBase, const Color(0xFF121212));
      expect(darkHighlight, const Color(0xFF1F1F1F));
      _expectNeutralGrayOrBlack(darkBase, 'dark shimmer base');
      _expectNeutralGrayOrBlack(darkHighlight, 'dark shimmer highlight');

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) {
              lightBase = AmoraLivShimmer.base(context);
              lightHighlight = AmoraLivShimmer.highlight(context);
              return const SizedBox.shrink();
            },
          ),
          mode: ThemeMode.light,
        ),
      );

      expect(lightBase, const Color(0xFFE8E8ED));
      expect(lightHighlight, const Color(0xFFF7F7FA));
    });

    testWidgets('Dark-mode screens render pure #000000 scaffolds while Light Mode stays untouched', (tester) async {
      final screens = <Widget>[
        const DarkModeScreen(),
        const SettingsScreen(),
        const EditProfileScreen(),
        const GetMoneyScreen(),
        const AddWithdrawalMethodScreen(),
        const PartnerProgramsScreen(),
        const PerformanceStatsScreen(),
        const AmoraCardsScreen(),
        const GiftsCollectionScreen(),
      ];

      for (final screen in screens) {
        await tester.pumpWidget(_wrap(screen, mode: ThemeMode.dark));
        await tester.pump();

        final darkScaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
        final darkBg = darkScaffold.backgroundColor ??
            Theme.of(tester.element(find.byType(Scaffold).first))
                .scaffoldBackgroundColor;
        expect(
          darkBg,
          Colors.black,
          reason: '${screen.runtimeType} dark Scaffold must be pure #000000',
        );

        await tester.pumpWidget(_wrap(screen, mode: ThemeMode.light));
        await tester.pump();

        final lightScaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
        final lightBg = lightScaffold.backgroundColor ??
            Theme.of(tester.element(find.byType(Scaffold).first))
                .scaffoldBackgroundColor;
        expect(
          lightBg,
          isNot(Colors.black),
          reason: '${screen.runtimeType} light Scaffold must NOT become black',
        );
      }
    });
  });
}
