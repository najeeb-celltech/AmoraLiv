import 'dart:io';

import 'package:appwrite/models.dart' as models;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/profile/data/profile_providers.dart';
import '../../features/profile/data/profile_repository.dart';
import '../../features/profile/presentation/account_settings_screen.dart';
import '../../features/social/data/social_repository.dart';
import '../di/injector.dart';
import '../theme/app_theme.dart';
import 'tap_bounce.dart';

/// Universal user avatar widget for headers, navigation, and profile entrypoints.
/// Automatically stays synchronized with the user's active profile in real-time.
class CurrentUserAvatar extends ConsumerWidget {
  final double size;
  final VoidCallback? onTap;
  final bool showBorder;
  final Color? borderColor;
  final String fallbackAsset;
  final models.Document? profile;
  final bool showBadge;

  const CurrentUserAvatar({
    super.key,
    this.size = 38,
    this.onTap,
    this.showBorder = true,
    this.borderColor,
    this.fallbackAsset = 'assets/images/koala_profile_cover.jpg',
    this.profile,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeProfile = ref.watch(myProfileProvider) ??
        (sl.isRegistered<ProfileRepository>()
            ? sl<ProfileRepository>().peekMine()
            : null) ??
        profile;

    final rawAvatar = (activeProfile?.data['avatarFileId'] as String?)?.trim() ?? '';
    final imageSize = showBadge ? (size * (784.0 / 864.0)) : size;

    Widget avatarImage;
    if (rawAvatar.isNotEmpty) {
      if (rawAvatar.startsWith('/') ||
          rawAvatar.contains(r':\') ||
          File(rawAvatar).existsSync()) {
        avatarImage = Image.file(
          File(rawAvatar),
          width: imageSize,
          height: imageSize,
          fit: BoxFit.cover,
        );
      } else if (rawAvatar == 'assets/images/koala_profile_cover.jpg' ||
          rawAvatar == 'koala' ||
          rawAvatar.startsWith('assets/')) {
        avatarImage = Image.asset(
          fallbackAsset,
          width: imageSize,
          height: imageSize,
          fit: BoxFit.cover,
        );
      } else if (rawAvatar.startsWith('http://') ||
          rawAvatar.startsWith('https://')) {
        avatarImage = CachedNetworkImage(
          imageUrl: rawAvatar,
          width: imageSize,
          height: imageSize,
          fit: BoxFit.cover,
          placeholder: (_, _) => Container(color: const Color(0xFFE0E0E0)),
          errorWidget: (_, _, _) => Image.asset(
            fallbackAsset,
            width: imageSize,
            height: imageSize,
            fit: BoxFit.cover,
          ),
        );
      } else {
        final avatarUrl = sl.isRegistered<SocialRepository>()
            ? sl<SocialRepository>().avatarUrl(rawAvatar)
            : '';
        if (avatarUrl.isNotEmpty) {
          avatarImage = CachedNetworkImage(
            imageUrl: avatarUrl,
            width: imageSize,
            height: imageSize,
            fit: BoxFit.cover,
            placeholder: (_, _) => Container(color: const Color(0xFFE0E0E0)),
            errorWidget: (_, _, _) => Image.asset(
              fallbackAsset,
              width: imageSize,
              height: imageSize,
              fit: BoxFit.cover,
            ),
          );
        } else {
          avatarImage = Image.asset(
            fallbackAsset,
            width: imageSize,
            height: imageSize,
            fit: BoxFit.cover,
          );
        }
      }
    } else {
      avatarImage = Image.asset(
        fallbackAsset,
        width: imageSize,
        height: imageSize,
        fit: BoxFit.cover,
      );
    }

    final Widget content;
    if (showBadge) {
      final frameWidth = size;
      final frameHeight = size * (944.0 / 864.0);
      final offset = (frameWidth - imageSize) / 2.0;

      content = SizedBox(
        width: frameWidth,
        height: frameHeight,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: offset,
              left: offset,
              child: SizedBox(
                width: imageSize,
                height: imageSize,
                child: ClipOval(child: avatarImage),
              ),
            ),
            IgnorePointer(
              child: Image.asset(
                'assets/images/vip_avatar_frame_rookie.png',
                width: frameWidth,
                height: frameHeight,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ),
          ],
        ),
      );
    } else {
      content = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: showBorder
              ? Border.all(
                  color: borderColor ?? Colors.white,
                  width: 1.6,
                )
              : null,
          boxShadow: showBorder
              ? [
                  BoxShadow(
                    color: context.amoraliv.ink.withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 1.5),
                  ),
                ]
              : null,
        ),
        child: ClipOval(child: avatarImage),
      );
    }

    return TapBounce(
      onTap: onTap ??
          () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AccountSettingsScreen(
                  profile: sl.isRegistered<ProfileRepository>()
                      ? sl<ProfileRepository>().peekMine()
                      : null,
                ),
              ),
            );
          },
      child: content,
    );
  }
}
