import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/di/injector.dart';
import '../../../core/env/app_env.dart';
import '../../../core/theme/app_theme.dart';

class UserBadgeRow extends StatelessWidget {
  final String purchaseBadgeLabel;
  final String purchaseBadgeColor;
  final String purchaseBadgeImageFileId;

  const UserBadgeRow({
    super.key,
    this.purchaseBadgeLabel = '',
    this.purchaseBadgeColor = '#f12cce',
    this.purchaseBadgeImageFileId = '',
  });

  @override
  Widget build(BuildContext context) {
    if (purchaseBadgeLabel.isEmpty && purchaseBadgeImageFileId.isEmpty) {
      return const SizedBox.shrink();
    }
    final url = sl<AppwriteService>().filePreview(
      AppEnv.badgeIconsBucket,
      purchaseBadgeImageFileId,
      width: 72,
      quality: 80,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          _Chip(
            label: purchaseBadgeLabel.isEmpty ? 'Badge' : purchaseBadgeLabel,
            color: _parse(purchaseBadgeColor),
            imageUrl: url,
          ),
        ],
      ),
    );
  }

  static Color _parse(String hex) {
    var h = hex.replaceFirst('#', '');
    if (h.length == 6) h = 'FF$h';
    final n = int.tryParse(h, radix: 16);
    if (n == null) return AppColors.brandPrimary;
    return Color(n);
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  final String imageUrl;
  const _Chip({required this.label, required this.color, this.imageUrl = ''});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (imageUrl.isNotEmpty) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                width: 18,
                height: 18,
                fit: BoxFit.contain,
                errorWidget: (context, url, error) => Icon(
                  Icons.workspace_premium,
                  size: 16,
                  color: color,
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}
