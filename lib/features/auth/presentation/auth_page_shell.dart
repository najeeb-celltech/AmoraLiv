import 'package:flutter/material.dart';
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
          child,
        ],
      ),
    );
  }
}
