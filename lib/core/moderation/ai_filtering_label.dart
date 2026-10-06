import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Small “AI filtering the content” chip shown on a just-sent bubble.
class AiFilteringLabel extends StatelessWidget {
  final bool onDark;
  const AiFilteringLabel({super.key, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final color = onDark
        ? Colors.white.withValues(alpha: 0.78)
        : context.amoraliv.muted;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 10,
            height: 10,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: color,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'AI filtering the content',
            style: TextStyle(
              fontFamily: 'DM Sans',
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
