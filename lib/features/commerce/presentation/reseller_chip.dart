import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../core/theme/app_theme.dart';

class ResellerChip extends StatelessWidget {
  final bool compact;
  const ResellerChip({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: AppColors.brandAccent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: AppColors.brandAccent.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Iconsax.shop, size: compact ? 11 : 12, color: AppColors.brandAccent),
          const SizedBox(width: 4),
          Text(
            'Reseller',
            style: TextStyle(
              color: AppColors.brandAccent,
              fontWeight: FontWeight.w800,
              fontSize: compact ? 10.5 : 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
