import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// Shows the "Not a Follower" popup dialog matching the uploaded reference design.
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
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: isDark ? const Color(0xFF2C2C2E) : vox.border,
            width: 1.0,
          ),
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top circle icon with subtle pink/maroon background
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? const Color(0xFF54222D)
                      : AppColors.brandPink.withValues(alpha: 0.15),
                ),
                child: const Center(
                  child: Icon(
                    Icons.person_add_alt_1_rounded,
                    color: Color(0xFFFA22CC),
                    size: 28,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Title
              Text(
                'Not a Follower',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Outfit',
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
                  fontFamily: 'Outfit',
                  color: isDark ? const Color(0xFF9E9E9E) : vox.muted,
                ),
              ),
              const SizedBox(height: 26),

              // Action buttons: Cancel & Continue
              Row(
                children: [
                  // Cancel button
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.of(dialogCtx).pop(false),
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1E1E1E)
                              : const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF4A4A4A)
                                : const Color(0xFFD1D5DB),
                            width: 1.2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : vox.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Continue button
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        Navigator.of(dialogCtx).pop(true);
                        onContinue();
                      },
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'Continue',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15,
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
