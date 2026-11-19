import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tap_bounce.dart';

/// Shows the "Not a Follower" popup dialog matching the app design system.
/// Supports both light and dark themes.
Future<bool?> showNotAFollowerDialog(
  BuildContext context, {
  required String name,
  required VoidCallback onContinue,
}) {
  return showDialog<bool>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.65),
    builder: (dialogCtx) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final vox = context.amoraliv;

      return Dialog(
        backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: isDark ? const Color(0xFF262626) : vox.border,
            width: 1.0,
          ),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Free icon without circle box and without special color
              Icon(
                Icons.person_add_alt_1_rounded,
                size: 48,
                color: isDark ? Colors.white : vox.ink,
              ),
              const SizedBox(height: 18),

              // Title
              Text(
                'Not a Follower',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Roboto',
                  color: isDark ? Colors.white : vox.ink,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),

              // Subtitle
              Text(
                'You are not a follower yet.\nWould you like to continue to chat?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.4,
                  fontFamily: 'Roboto',
                  color: isDark ? const Color(0xFF9E9E9E) : vox.muted,
                ),
              ),
              const SizedBox(height: 26),

              // Action buttons: Cancel & Continue (consistent pill style)
              Row(
                children: [
                  // Cancel button
                  Expanded(
                    child: TapBounce(
                      onTap: () => Navigator.of(dialogCtx).pop(false),
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1C1C1C)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF2E2E2E)
                                : vox.border,
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : vox.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Continue button
                  Expanded(
                    child: TapBounce(
                      onTap: () {
                        Navigator.of(dialogCtx).pop(true);
                        onContinue();
                      },
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: AppStyles.buttonGradient,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: [
                            AppStyles.glowShadow(
                              const Color(0xFFFA22CC),
                              blur: 16,
                              alpha: 0.25,
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'Continue',
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
