import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Brand accent colors (same in light and dark).
///
/// Palette: primary magenta `#f12cce`, secondary violet `#a265de`,
/// accent sky `#51a2ed`. Legacy `brandIndigo` / `brandPink` / `brandCyan`
/// names map onto those three so existing screens pick up the theme.
class AppColors {
  static const brandBg = Color(0xFFFFFFFF);
  static const brandSurface = Color(0xFFF9FAFB);
  static const brandDark = Color(0xFF0F0C2C);
  static const brandPrimary = Color(0xFFFA22CC);
  static const brandSecondary = Color(0xFF936CE0);
  static const brandAccent = Color(0xFF34ACEA);
  static const brandPrimaryLight = Color(0xFFDC38D5);
  static const brandIndigo = brandSecondary;
  static const brandIndigoLight = Color(0xFFB851D9);
  static const brandPink = brandPrimary;
  static const brandCyan = brandAccent;
  static const brandTeal = Color(0xFF34D399);
  static const brandNight = Color(0xFF0F0C1B);
  static const textMuted = Color(0xFF6B7280);
  static const textSubtle = Color(0xFF4B5563);
  static const textLight = Color(0xFF9CA3AF);
  static const inputFill = Color(0xFFF9FAFB);
  static const borderLight = Color(0xFFE5E7EB);
  static const cardBorder = Color(0xFFF1F0F5);

  // Dark-mode surfaces
  static const darkScaffold = Color(0xFF000000);
  static const darkSurface = Color(0xFF000000);
  static const darkCard = Color(0xFF121212);
  static const darkBorder = Color(0xFF262626);
  static const darkInput = Color(0xFF121212);
  static const darkMuted = Color(0xFF9CA3AF);
  static const darkSubtle = Color(0xFFB8BCC8);
}

/// Semantic colors that flip with the active theme.
@immutable
class AmoraLivColors extends ThemeExtension<AmoraLivColors> {
  final Color muted;
  final Color subtle;
  final Color border;
  final Color inputFill;
  final Color card;
  final Color ink; // primary text / icons on surface

  const AmoraLivColors({
    required this.muted,
    required this.subtle,
    required this.border,
    required this.inputFill,
    required this.card,
    required this.ink,
  });

  static const light = AmoraLivColors(
    muted: AppColors.textMuted,
    subtle: AppColors.textSubtle,
    border: AppColors.borderLight,
    inputFill: AppColors.inputFill,
    card: Colors.white,
    ink: AppColors.brandDark,
  );

  static const dark = AmoraLivColors(
    muted: AppColors.darkMuted,
    subtle: AppColors.darkSubtle,
    border: AppColors.darkBorder,
    inputFill: AppColors.darkInput,
    card: AppColors.darkCard,
    ink: Color(0xFFF3F4F6),
  );

  @override
  AmoraLivColors copyWith({
    Color? muted,
    Color? subtle,
    Color? border,
    Color? inputFill,
    Color? card,
    Color? ink,
  }) {
    return AmoraLivColors(
      muted: muted ?? this.muted,
      subtle: subtle ?? this.subtle,
      border: border ?? this.border,
      inputFill: inputFill ?? this.inputFill,
      card: card ?? this.card,
      ink: ink ?? this.ink,
    );
  }

  @override
  AmoraLivColors lerp(ThemeExtension<AmoraLivColors>? other, double t) {
    if (other is! AmoraLivColors) return this;
    return AmoraLivColors(
      muted: Color.lerp(muted, other.muted, t)!,
      subtle: Color.lerp(subtle, other.subtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      inputFill: Color.lerp(inputFill, other.inputFill, t)!,
      card: Color.lerp(card, other.card, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
    );
  }
}

extension AmoraLivThemeX on BuildContext {
  AmoraLivColors get amoraliv {
    return Theme.of(this).extension<AmoraLivColors>() ?? AmoraLivColors.light;
  }

  ColorScheme get colors => Theme.of(this).colorScheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

/// AmoraLiv shared visual constants.
class AppStyles {
  static const pillRadius = BorderRadius.all(Radius.circular(28));
  static const cardRadius = BorderRadius.all(Radius.circular(20));
  static const chipRadius = BorderRadius.all(Radius.circular(999));

  static BoxShadow softShadow({double blur = 20, double alpha = 0.08}) =>
      BoxShadow(
          color: Colors.black.withValues(alpha: alpha),
          blurRadius: blur,
          offset: const Offset(0, 6));

  static BoxShadow glowShadow(Color c, {double blur = 20, double alpha = 0.35}) =>
      BoxShadow(
          color: c.withValues(alpha: alpha),
          blurRadius: blur,
          offset: const Offset(0, 8));

  static const buttonGradient = LinearGradient(
    colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

ThemeData buildLightTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.brandPrimary,
    brightness: Brightness.light,
    surface: Colors.white,
    primary: AppColors.brandPrimary,
    secondary: AppColors.brandSecondary,
    tertiary: AppColors.brandAccent,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    fontFamily: 'Roboto',
    extensions: const [AmoraLivColors.light],
  );

  return _finishTheme(base, ink: AppColors.brandDark, border: AppColors.cardBorder);
}

ThemeData buildDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.brandPrimary,
    brightness: Brightness.dark,
    surface: AppColors.darkSurface,
    primary: AppColors.brandPrimaryLight,
    secondary: AppColors.brandSecondary,
    tertiary: AppColors.brandAccent,
  ).copyWith(
    surface: AppColors.darkSurface,
    surfaceDim: AppColors.darkScaffold,
    surfaceBright: const Color(0xFF1E1E1E),
    surfaceContainerLowest: AppColors.darkScaffold,
    surfaceContainerLow: const Color(0xFF0A0A0A),
    surfaceContainer: AppColors.darkCard,
    surfaceContainerHigh: AppColors.darkCard,
    surfaceContainerHighest: const Color(0xFF1C1C1C),
    surfaceTint: Colors.transparent,
    onSurface: const Color(0xFFF3F4F6),
    onSurfaceVariant: AppColors.darkMuted,
    outline: AppColors.darkBorder,
    outlineVariant: const Color(0xFF1E1E1E),
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.darkScaffold,
    canvasColor: AppColors.darkScaffold,
    cardColor: AppColors.darkCard,
    fontFamily: 'Roboto',
    extensions: const [AmoraLivColors.dark],
  );

  return _finishTheme(base,
          ink: const Color(0xFFF3F4F6), border: AppColors.darkBorder)
      .copyWith(
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.darkScaffold,
      selectedItemColor: AppColors.brandPrimary,
      unselectedItemColor: AppColors.darkMuted,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.darkCard,
      modalBackgroundColor: AppColors.darkCard,
      surfaceTintColor: Colors.transparent,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.darkCard,
      surfaceTintColor: Colors.transparent,
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: AppColors.darkCard,
      surfaceTintColor: Colors.transparent,
    ),
    drawerTheme: const DrawerThemeData(
      backgroundColor: AppColors.darkScaffold,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.darkScaffold,
      surfaceTintColor: Colors.transparent,
    ),
  );
}

ThemeData _finishTheme(ThemeData base, {required Color ink, required Color border}) {
  final vox = base.extension<AmoraLivColors>() ?? AmoraLivColors.light;
  return base.copyWith(
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (_) => const Icon(
        Icons.arrow_back_ios_new_rounded,
        size: 20,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: base.scaffoldBackgroundColor,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: base.brightness == Brightness.dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: base.brightness == Brightness.dark ? Brightness.dark : Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: Colors.black,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      titleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        color: ink,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
      iconTheme: IconThemeData(color: ink),
    ),
    cardTheme: base.cardTheme.copyWith(
      elevation: 0,
      color: vox.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: AppStyles.cardRadius,
        side: BorderSide(color: border, width: 1),
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: vox.card,
      selectedItemColor: AppColors.brandPrimary,
      unselectedItemColor: vox.muted,
    ),
    dividerTheme: DividerThemeData(color: vox.border, thickness: 1, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFFFA22CC),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: const RoundedRectangleBorder(borderRadius: AppStyles.pillRadius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFFA22CC),
        foregroundColor: Colors.white,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: const RoundedRectangleBorder(borderRadius: AppStyles.pillRadius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.brandPrimary,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: vox.inputFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: vox.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: vox.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.brandPrimary, width: 1.5),
      ),
      hintStyle: TextStyle(color: vox.muted),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: vox.inputFill,
      selectedColor: AppColors.brandPrimary,
      labelStyle: TextStyle(color: ink, fontWeight: FontWeight.w600),
      side: BorderSide(color: vox.border),
      shape: const RoundedRectangleBorder(borderRadius: AppStyles.chipRadius),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: ink,
      unselectedLabelColor: vox.muted,
      indicatorColor: ink,
    ),
    textTheme: TextTheme(
      displayLarge: TextStyle(fontFamily: 'Roboto', color: ink, fontWeight: FontWeight.w800, letterSpacing: -0.5),
      displayMedium: TextStyle(fontFamily: 'Roboto', color: ink, fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineLarge: TextStyle(fontFamily: 'Roboto', color: ink, fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineMedium: TextStyle(fontFamily: 'Roboto', color: ink, fontWeight: FontWeight.w700, letterSpacing: -0.3),
      titleLarge: TextStyle(fontFamily: 'Roboto', color: ink, fontWeight: FontWeight.w700),
      titleMedium: TextStyle(fontFamily: 'Roboto', color: ink, fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(fontFamily: 'Roboto', color: ink),
      bodyMedium: TextStyle(fontFamily: 'Roboto', color: vox.subtle),
      labelLarge: TextStyle(fontFamily: 'Roboto', color: ink, fontWeight: FontWeight.w700),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}
