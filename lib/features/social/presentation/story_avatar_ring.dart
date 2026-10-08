import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/presence/presence_status.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_shimmer.dart';
import '../../../core/widgets/tap_bounce.dart';

/// Profile / story avatar with an Instagram-style ring.
///
/// - No story: grey ring
/// - Unseen story: brand gradient
/// - Seen story: muted grey ring
class StoryAvatarRing extends StatelessWidget {
  final double size;
  final String displayName;
  final String? imageUrl;
  final bool hasStory;
  final bool seen;
  final VoidCallback? onTap;
  final Widget? fallback;
  final PresenceKind? presence;
  final bool showPresenceDot;

  const StoryAvatarRing({
    super.key,
    required this.size,
    required this.displayName,
    this.imageUrl,
    this.hasStory = false,
    this.seen = false,
    this.onTap,
    this.fallback,
    this.presence,
    this.showPresenceDot = false,
  });

  bool get _unseenStory => hasStory && !seen;

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final grey = hasStory
        ? vox.muted.withValues(alpha: 0.85)
        : vox.muted.withValues(alpha: 0.55);
    final ringWidth = size >= 80 ? 3.2 : 2.5;
    final inset = ringWidth;
    final dot = size >= 56 ? 14.0 : 12.0;

    final avatar = SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            padding: EdgeInsets.all(inset),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: _unseenStory
                  ? LinearGradient(
                      colors: [
                        AppColors.brandPrimary,
                        AppColors.brandSecondary,
                        AppColors.brandAccent,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: _unseenStory ? null : grey,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(2),
                child: ClipOval(child: _photo(context)),
              ),
            ),
          ),
          if (showPresenceDot && presence == PresenceKind.online)
            Positioned(
              right: 2,
              bottom: 2,
              child: Container(
                width: dot,
                height: dot,
                decoration: BoxDecoration(
                  color: presence!.dotColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: vox.card, width: 2),
                ),
              ),
            ),
        ],
      ),
    );

    if (onTap == null) return avatar;
    return TapBounce(onTap: onTap, child: avatar);
  }

  Widget _photo(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.cover,
        placeholder: (_, _) => AmoraLivShimmer(
          child: ColoredBox(color: context.amoraliv.inputFill),
        ),
        errorWidget: (_, _, _) =>
            fallback ?? _Initials(name: displayName, size: size),
      );
    }
    return fallback ?? _Initials(name: displayName, size: size);
  }
}

class _Initials extends StatelessWidget {
  final String name;
  final double size;
  const _Initials({required this.name, required this.size});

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
    return ColoredBox(
      color: AppColors.brandNight,
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: size * 0.28,
            fontFamily: 'Roboto',
          ),
        ),
      ),
    );
  }
}
