import 'dart:io';

import 'package:appwrite/models.dart' as models;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/profile/data/profile_providers.dart';
import '../../features/profile/data/profile_repository.dart';
import '../../features/profile/data/vip_tier_service.dart';
import '../../features/profile/presentation/account_settings_screen.dart';
import '../../features/social/data/social_repository.dart';
import '../di/injector.dart';
import '../theme/app_theme.dart';
import 'tap_bounce.dart';

/// Reusable avatar widget that fits any user's profile picture cleanly inside
/// their VIP tier frame (`Rookie` through `Amora Black`) with zero gap or bleed.
///
/// Use [VipFramedAvatar] for any user (feed creators, live hosts, chat users,
/// leaderboard rows, or profile headers) by passing [vipTier] or resolving it
/// via [VipTierResolver.resolve].
class VipFramedAvatar extends StatelessWidget {
  final String rawAvatar;
  final VipTierType vipTier;
  final double size;
  final String fallbackAsset;
  final VoidCallback? onTap;

  const VipFramedAvatar({
    super.key,
    required this.rawAvatar,
    required this.vipTier,
    this.size = 38,
    this.fallbackAsset = 'assets/images/koala_profile_cover.jpg',
    this.onTap,
  });

  /// Convenience factory resolving a user's [VipTierType] from backend user/doc
  /// attributes (`vipTier`, `vip_tier`, `vipLevel`, etc.) or [coinBalance].
  factory VipFramedAvatar.fromUserData({
    Key? key,
    required String rawAvatar,
    Map<String, dynamic>? userData,
    int? coinBalance,
    VipTierType? explicitTier,
    double size = 38,
    String fallbackAsset = 'assets/images/koala_profile_cover.jpg',
    VoidCallback? onTap,
  }) {
    final resolved = VipTierResolver.resolve(
      explicitOverride: explicitTier,
      profileData: userData,
      coinBalance: coinBalance,
    );
    return VipFramedAvatar(
      key: key,
      rawAvatar: rawAvatar,
      vipTier: resolved,
      size: size,
      fallbackAsset: fallbackAsset,
      onTap: onTap,
    );
  }

  static Widget buildAvatarImage({
    required BuildContext context,
    required String rawAvatar,
    required double width,
    required double height,
    String fallbackAsset = 'assets/images/koala_profile_cover.jpg',
  }) {
    final placeholderColor =
        context.isDark ? const Color(0xFF1A1A1A) : const Color(0xFFE0E0E0);

    Widget fallback() => Image.asset(
          fallbackAsset,
          width: width,
          height: height,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          filterQuality: FilterQuality.medium,
        );

    final trimmed = rawAvatar.trim();
    if (trimmed.isNotEmpty) {
      if (trimmed == 'assets/images/koala_profile_cover.jpg' ||
          trimmed == 'koala' ||
          trimmed.startsWith('assets/')) {
        final assetPath =
            trimmed.startsWith('assets/') ? trimmed : fallbackAsset;
        return Image.asset(
          assetPath,
          width: width,
          height: height,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => fallback(),
        );
      } else if (trimmed.startsWith('/') ||
          trimmed.contains(r':\') ||
          File(trimmed).existsSync()) {
        return Image.file(
          File(trimmed),
          width: width,
          height: height,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          filterQuality: FilterQuality.medium,
          errorBuilder: (_, _, _) => fallback(),
        );
      } else if (trimmed.startsWith('http://') ||
          trimmed.startsWith('https://')) {
        return CachedNetworkImage(
          imageUrl: trimmed,
          width: width,
          height: height,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          filterQuality: FilterQuality.medium,
          placeholder: (_, _) =>
              SizedBox.expand(child: ColoredBox(color: placeholderColor)),
          errorWidget: (_, _, _) => fallback(),
        );
      } else {
        final avatarUrl = sl.isRegistered<SocialRepository>()
            ? sl<SocialRepository>().avatarUrl(trimmed)
            : '';
        if (avatarUrl.isNotEmpty) {
          return CachedNetworkImage(
            imageUrl: avatarUrl,
            width: width,
            height: height,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            filterQuality: FilterQuality.medium,
            placeholder: (_, _) =>
                SizedBox.expand(child: ColoredBox(color: placeholderColor)),
            errorWidget: (_, _, _) => fallback(),
          );
        }
      }
    }
    return fallback();
  }

  @override
  Widget build(BuildContext context) {
    final frameSpec = VipAvatarFrameSpec.forTier(vipTier);
    final framed = LayoutBuilder(
      builder: (context, constraints) {
        final layout = frameSpec.layoutFor(
          size,
          maxWidth: constraints.hasBoundedWidth ? constraints.maxWidth : null,
          maxHeight:
              constraints.hasBoundedHeight ? constraints.maxHeight : null,
        );
        final avatarImage = buildAvatarImage(
          context: context,
          rawAvatar: rawAvatar,
          width: layout.avatarWidth,
          height: layout.avatarHeight,
          fallbackAsset: fallbackAsset,
        );

        return SizedBox(
          width: layout.frameWidth,
          height: layout.frameHeight,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: layout.avatarTop,
                left: layout.avatarLeft,
                child: SizedBox(
                  width: layout.avatarWidth,
                  height: layout.avatarHeight,
                  child: ClipOval(
                    clipBehavior: Clip.antiAlias,
                    child: avatarImage,
                  ),
                ),
              ),
              IgnorePointer(
                child: Image.asset(
                  frameSpec.assetPath,
                  width: layout.frameWidth,
                  height: layout.frameHeight,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.high,
                ),
              ),
            ],
          ),
        );
      },
    );

    if (onTap == null) return framed;
    return TapBounce(onTap: onTap!, child: framed);
  }
}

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
  final VipTierType? vipTier;

  const CurrentUserAvatar({
    super.key,
    this.size = 38,
    this.onTap,
    this.showBorder = true,
    this.borderColor,
    this.fallbackAsset = 'assets/images/koala_profile_cover.jpg',
    this.profile,
    this.showBadge = false,
    this.vipTier,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeProfile = ref.watch(myProfileProvider) ??
        (sl.isRegistered<ProfileRepository>()
            ? sl<ProfileRepository>().peekMine()
            : null) ??
        profile;

    final rawAvatar = (activeProfile?.data['avatarFileId'] as String?)?.trim() ?? '';

    final Widget content;
    if (showBadge) {
      final overrideTier = ref.watch(vipTierOverrideProvider);
      final walletAsync = ref.watch(vipWalletStateProvider);
      final VipTierType resolvedTier = VipTierResolver.resolve(
        explicitOverride: vipTier ?? overrideTier,
        wallet: walletAsync.valueOrNull,
        profileData: activeProfile?.data,
      );

      content = VipFramedAvatar(
        rawAvatar: rawAvatar,
        vipTier: resolvedTier,
        size: size,
        fallbackAsset: fallbackAsset,
      );
    } else {
      final avatarImage = VipFramedAvatar.buildAvatarImage(
        context: context,
        rawAvatar: rawAvatar,
        width: size,
        height: size,
        fallbackAsset: fallbackAsset,
      );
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
        child: ClipOval(
          clipBehavior: Clip.antiAlias,
          child: avatarImage,
        ),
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
