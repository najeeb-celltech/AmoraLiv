import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_brand.dart';

/// Shared themed background for profile-setup / KYC screens.
class AuthPageShell extends StatelessWidget {
  final Widget child;
  final bool showLightBgImage;

  const AuthPageShell({
    super.key,
    required this.child,
    this.showLightBgImage = true,
  });

  @override
  Widget build(BuildContext context) {
    applyAmoraLivSystemUi(context);
    final scaffold = Theme.of(context).scaffoldBackgroundColor;
    return Scaffold(
      backgroundColor: scaffold,
      body: Stack(
        children: [
          Container(color: scaffold),
          if (context.isDark)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.darkSurface,
                      scaffold,
                      AppColors.brandPrimary.withValues(alpha: 0.10),
                    ],
                  ),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}
