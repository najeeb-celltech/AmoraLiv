import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:amoraliv/core/theme/app_theme.dart';

import '../presence/presence_status.dart';

/// Circular profile image with a presence status dot (green / orange / grey).
class PresenceAvatar extends StatelessWidget {
  final double size;
  final String? imageUrl;
  final String displayName;
  final PresenceKind presence;
  final bool showDot;
  final double? dotSize;
  final Widget? fallback;
  final bool isLive;

  const PresenceAvatar({
    super.key,
    required this.size,
    required this.displayName,
    this.imageUrl,
    this.presence = PresenceKind.offline,
    this.showDot = true,
    this.dotSize,
    this.fallback,
    this.isLive = false,
  });

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final dot = dotSize ?? (size >= 56 ? 14.0 : size >= 44 ? 12.0 : 10.0);
    final border = (size * 0.04).clamp(1.5, 2.5);

    final avatarContent = SizedBox(
      width: size,
      height: size,
      child: imageUrl != null && imageUrl!.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: imageUrl!,
              fit: BoxFit.cover,
              errorWidget: (_, _, _) =>
                  fallback ?? _InitialsAvatar(name: displayName, size: size),
            )
          : (fallback ?? _InitialsAvatar(name: displayName, size: size)),
    );

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: isLive
                ? const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFFFA22CC),
                        Color(0xFF936CE0),
                        Color(0xFF34ACEA),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  )
                : null,
            child: Padding(
              padding: EdgeInsets.all(isLive ? 2.2 : 0),
              child: isLive
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        shape: BoxShape.circle,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(1.8),
                        child: ClipOval(child: avatarContent),
                      ),
                    )
                  : ClipOval(child: avatarContent),
            ),
          ),
          if (showDot && presence == PresenceKind.online)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  color: presence.dotColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: vox.card, width: border),
                  boxShadow: [
                    BoxShadow(
                      color: context.amoraliv.ink.withValues(alpha: 0.18),
                      blurRadius: 3,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  final String name;
  final double size;
  const _InitialsAvatar({required this.name, required this.size});

  @override
  Widget build(BuildContext context) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    final initials = parts.isEmpty
        ? '?'
        : (parts.length == 1
            ? parts.first.characters.first.toUpperCase()
            : '${parts.first.characters.first}${parts.last.characters.first}'
                .toUpperCase());
    final palette = <List<Color>>[
      [AppColors.brandPrimary, AppColors.brandSecondary],
      [AppColors.brandSecondary, AppColors.brandAccent],
      [AppColors.brandAccent, AppColors.brandPrimary],
      [AppColors.brandPrimary, AppColors.brandAccent],
    ];
    final colors = palette[name.hashCode.abs() % palette.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors),
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.34,
          fontFamily: 'Roboto',
        ),
      ),
    );
  }
}
