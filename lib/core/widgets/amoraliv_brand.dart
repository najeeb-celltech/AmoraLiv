import 'package:flutter/material.dart';
import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:flutter/services.dart';

/// Transparent brand mark for splash / auth / headers.
class AmoraLivBrandLogo extends StatelessWidget {
  final double size;
  const AmoraLivBrandLogo({super.key, this.size = 72});

  static const assetPath = 'assets/branding/app_icon.png';
  static const wordmarkWhite = 'assets/branding/logo_white.png';
  static const wordmarkColor = 'assets/branding/logo.png';
  static const logoText = 'assets/branding/logo_text.png';

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: vox.card,
        boxShadow: [
          BoxShadow(
            color: context.amoraliv.ink.withValues(alpha: context.isDark ? 0.35 : 0.06),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.all(size * 0.12),
      child: Image.asset(assetPath, fit: BoxFit.contain),
    );
  }
}

/// Horizontal brand mark (icon + Amora Liv). White on dark, color on light.
class AmoraLivWordmark extends StatelessWidget {
  final double height;
  const AmoraLivWordmark({super.key, this.height = 32});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      context.isDark
          ? AmoraLivBrandLogo.wordmarkWhite
          : AmoraLivBrandLogo.wordmarkColor,
      height: height,
      fit: BoxFit.contain,
      alignment: Alignment.centerLeft,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) => Text(
        'AmoraLiv',
        style: TextStyle(
          fontFamily: 'Roboto',
          fontSize: height * 0.72,
          fontWeight: FontWeight.w900,
          color: context.amoraliv.ink,
        ),
      ),
    );
  }
}

/// Match status-bar icon contrast to the active theme.
void applyAmoraLivSystemUi(BuildContext context) {
  final dark = context.isDark;
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    statusBarBrightness: dark ? Brightness.dark : Brightness.light,
    systemStatusBarContrastEnforced: false,
  ));
}
