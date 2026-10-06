import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_theme.dart';

/// Compact System / Light / Dark control used on People and Profile.
class ThemeModePill extends StatelessWidget {
  final ThemeMode mode;
  final ValueChanged<ThemeMode> onChanged;

  const ThemeModePill({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final options = <(ThemeMode, IconData, String)>[
      (ThemeMode.system, LucideIcons.smartphone, 'System'),
      (ThemeMode.light, LucideIcons.sun, 'Light'),
      (ThemeMode.dark, LucideIcons.moon, 'Dark'),
    ];

    return Container(
      margin: const EdgeInsets.only(right: 2),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: vox.inputFill,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: vox.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final o in options)
            Tooltip(
              message: o.$3,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onChanged(o.$1),
                  borderRadius: BorderRadius.circular(999),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: mode == o.$1
                          ? AppColors.brandIndigo.withValues(alpha: 0.16)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Icon(
                      o.$2,
                      size: 15,
                      color: mode == o.$1 ? AppColors.brandIndigo : vox.muted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
