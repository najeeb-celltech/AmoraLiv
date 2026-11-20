import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/injector.dart';
import '../../wallet/data/wallet_repository.dart';
import '../../wallet/presentation/wallet_providers.dart';
import 'profile_providers.dart';

/// VIP tiers ordered from lowest ([rookie]) to highest ([amoraBlack]).
enum VipTierType {
  rookie(
    displayName: 'Rookie',
    assetPath: 'assets/images/vip_badge_rookie.png',
    glowColor: Color(0xFFC47B54),
    requiredCoins: 0,
  ),
  bronze(
    displayName: 'Bronze',
    assetPath: 'assets/images/vip_badge_bronze.png',
    glowColor: Color(0xFFCD7F32),
    requiredCoins: 10000,
  ),
  silver(
    displayName: 'Silver',
    assetPath: 'assets/images/vip_badge_silver.png',
    glowColor: Color(0xFF94A3B8),
    requiredCoins: 50000,
  ),
  royalGold(
    displayName: 'Royal Gold',
    assetPath: 'assets/images/vip_badge_royal_gold.png',
    glowColor: Color(0xFFF59E0B),
    requiredCoins: 150000,
  ),
  imperialPlatinum(
    displayName: 'Imperial Platinum',
    assetPath: 'assets/images/vip_badge_imperial_platinum.png',
    glowColor: Color(0xFF38BDF8),
    requiredCoins: 500000,
  ),
  diamond(
    displayName: 'Diamond',
    assetPath: 'assets/images/vip_badge_diamond.png',
    glowColor: Color(0xFFE11D48),
    requiredCoins: 1500000,
  ),
  amoraBlack(
    displayName: 'Amora Black',
    assetPath: 'assets/images/vip_badge_amora_black.png',
    glowColor: Color(0xFFA855F7),
    requiredCoins: 5000000,
  );

  final String displayName;
  final String assetPath;
  final Color glowColor;
  final int requiredCoins;

  const VipTierType({
    required this.displayName,
    required this.assetPath,
    required this.glowColor,
    required this.requiredCoins,
  });

  static VipTierType fromName(String name) {
    final lower = name.toLowerCase().trim();
    if (lower.contains('rookie')) return VipTierType.rookie;
    if (lower.contains('bronze')) return VipTierType.bronze;
    if (lower.contains('silver')) return VipTierType.silver;
    if (lower.contains('royal') || lower.contains('gold')) {
      return VipTierType.royalGold;
    }
    if (lower.contains('imperial') || lower.contains('platinum')) {
      return VipTierType.imperialPlatinum;
    }
    if (lower.contains('diamond')) return VipTierType.diamond;
    if (lower.contains('black') || lower.contains('amora')) {
      return VipTierType.amoraBlack;
    }
    return VipTierType.rookie;
  }

  /// Parses a backend string (`"bronze"`, `"royal_gold"`, `"Royal Gold"`) or
  /// numeric tier index (`0` = Rookie, `1` = Bronze, ... `6` = Amora Black).
  static VipTierType? tryParse(dynamic raw) {
    if (raw == null) return null;
    if (raw is VipTierType) return raw;
    if (raw is num) {
      final idx = raw.toInt();
      if (idx < 0 || idx >= VipTierType.values.length) return null;
      return VipTierType.values[idx];
    }
    final text = raw.toString().trim().toLowerCase();
    if (text.isEmpty) return null;
    final asInt = int.tryParse(text);
    if (asInt != null && asInt >= 0 && asInt < VipTierType.values.length) {
      return VipTierType.values[asInt];
    }
    if (text.contains('rookie')) return VipTierType.rookie;
    if (text.contains('bronze')) return VipTierType.bronze;
    if (text.contains('silver')) return VipTierType.silver;
    if (text.contains('royal') || text.contains('gold')) {
      return VipTierType.royalGold;
    }
    if (text.contains('imperial') || text.contains('platinum')) {
      return VipTierType.imperialPlatinum;
    }
    if (text.contains('diamond')) return VipTierType.diamond;
    if (text.contains('black') || text.contains('amora')) {
      return VipTierType.amoraBlack;
    }
    return null;
  }

  /// Resolves the highest tier whose [requiredCoins] threshold is reached.
  static VipTierType fromCoins(int coins) {
    for (int i = VipTierType.values.length - 1; i >= 0; i--) {
      final tier = VipTierType.values[i];
      if (coins >= tier.requiredCoins) {
        return tier;
      }
    }
    return VipTierType.rookie;
  }
}

/// Proportional aperture and scaling geometry for a VIP avatar frame PNG so
/// any user profile image fits cleanly inside the frame at any widget size.
@immutable
class VipAvatarFrameSpec {
  final String assetPath;

  /// Width multiplier relative to base `CurrentUserAvatar.size` so ornate
  /// frames (with side laurels/crowns) keep the same header height as Rookie.
  final double widthScale;

  /// Image aspect ratio (`naturalWidth / naturalHeight`).
  final double aspectRatio;

  /// Inner avatar opening size as a fraction of rendered frame width/height.
  final double avatarWidthFraction;
  final double avatarHeightFraction;

  /// Inner avatar opening center as a fraction of rendered frame width/height.
  final double avatarCenterXFraction;
  final double avatarCenterYFraction;

  const VipAvatarFrameSpec({
    required this.assetPath,
    required this.widthScale,
    required this.aspectRatio,
    required this.avatarWidthFraction,
    required this.avatarHeightFraction,
    required this.avatarCenterXFraction,
    required this.avatarCenterYFraction,
  });

  /// Compute exact responsive frame & inner avatar rectangles for [baseSize].
  /// Clamps uniformly if [maxWidth] or [maxHeight] are tighter than ideal.
  ({
    double frameWidth,
    double frameHeight,
    double avatarWidth,
    double avatarHeight,
    double avatarLeft,
    double avatarTop,
  }) layoutFor(double baseSize, {double? maxWidth, double? maxHeight}) {
    double fw = baseSize * widthScale;
    double fh = fw / aspectRatio;

    double fit = 1.0;
    if (maxWidth != null && maxWidth.isFinite && maxWidth > 0 && fw > maxWidth) {
      fit = fit < (maxWidth / fw) ? fit : (maxWidth / fw);
    }
    if (maxHeight != null &&
        maxHeight.isFinite &&
        maxHeight > 0 &&
        fh > maxHeight) {
      fit = fit < (maxHeight / fh) ? fit : (maxHeight / fh);
    }
    fw *= fit;
    fh *= fit;
    // Prevent IEEE-754 multiplication rounding (e.g. 40.00000000000001) from
    // exceeding strict BoxConstraints caps by 1 ULP.
    if (maxWidth != null && maxWidth.isFinite && fw > maxWidth) fw = maxWidth;
    if (maxHeight != null && maxHeight.isFinite && fh > maxHeight) fh = maxHeight;

    final aw = fw * avatarWidthFraction;
    final ah = fh * avatarHeightFraction;
    final left = (fw * avatarCenterXFraction) - (aw / 2.0);
    final top = (fh * avatarCenterYFraction) - (ah / 2.0);
    return (
      frameWidth: fw,
      frameHeight: fh,
      avatarWidth: aw,
      avatarHeight: ah,
      avatarLeft: left,
      avatarTop: top,
    );
  }

  /// Rookie bezel frame (`864 x 944`).
  static const rookie = VipAvatarFrameSpec(
    assetPath: 'assets/images/vip_avatar_frame_rookie.png',
    widthScale: 1.0,
    aspectRatio: 864.0 / 944.0,
    avatarWidthFraction: 806.98 / 864.0,
    avatarHeightFraction: 782.46 / 944.0,
    avatarCenterXFraction: 432.00 / 864.0,
    avatarCenterYFraction: 432.10 / 944.0,
  );

  /// Bronze laurel + crown + star shield frame (`935 x 916`).
  static const bronze = VipAvatarFrameSpec(
    assetPath: 'assets/images/vip_avatar_frame_bronze.png',
    widthScale: 1.12,
    aspectRatio: 935.0 / 916.0,
    avatarWidthFraction: 751.02 / 935.0,
    avatarHeightFraction: 700.12 / 916.0,
    avatarCenterXFraction: 466.50 / 935.0,
    avatarCenterYFraction: 443.65 / 916.0,
  );

  /// Silver sapphire-crown + laurel + star shield frame (`910 x 914`).
  static const silver = VipAvatarFrameSpec(
    assetPath: 'assets/images/vip_avatar_frame_silver.png',
    widthScale: 1.11,
    aspectRatio: 910.0 / 914.0,
    avatarWidthFraction: 728.29 / 910.0,
    avatarHeightFraction: 669.48 / 914.0,
    avatarCenterXFraction: 454.25 / 910.0,
    avatarCenterYFraction: 457.15 / 914.0,
  );

  /// Royal Gold ruby-crown + laurel + star shield frame (`904 x 958`).
  static const royalGold = VipAvatarFrameSpec(
    assetPath: 'assets/images/vip_avatar_frame_royal_gold.png',
    widthScale: 1.05,
    aspectRatio: 904.0 / 958.0,
    avatarWidthFraction: 707.00 / 904.0,
    avatarHeightFraction: 652.70 / 958.0,
    avatarCenterXFraction: 451.45 / 904.0,
    avatarCenterYFraction: 490.50 / 958.0,
  );

  /// Imperial Platinum winged sapphire-diamond crown frame (`1024 x 905`).
  static const imperialPlatinum = VipAvatarFrameSpec(
    assetPath: 'assets/images/vip_avatar_frame_imperial_platinum.png',
    widthScale: 1.25,
    aspectRatio: 1024.0 / 905.0,
    avatarWidthFraction: 580.80 / 1024.0,
    avatarHeightFraction: 555.26 / 905.0,
    avatarCenterXFraction: 509.90 / 1024.0,
    avatarCenterYFraction: 455.85 / 905.0,
  );

  /// Diamond winged crimson-ruby crown frame (`1017 x 790`).
  static const diamond = VipAvatarFrameSpec(
    assetPath: 'assets/images/vip_avatar_frame_diamond.png',
    widthScale: 1.42,
    aspectRatio: 1017.0 / 790.0,
    avatarWidthFraction: 586.35 / 1017.0,
    avatarHeightFraction: 553.75 / 790.0,
    avatarCenterXFraction: 506.75 / 1017.0,
    avatarCenterYFraction: 427.65 / 790.0,
  );

  /// Amora Black winged obsidian-amethyst crown frame (`1019 x 897`).
  static const amoraBlack = VipAvatarFrameSpec(
    assetPath: 'assets/images/vip_avatar_frame_amora_black.png',
    widthScale: 1.26,
    aspectRatio: 1019.0 / 897.0,
    avatarWidthFraction: 617.84 / 1019.0,
    avatarHeightFraction: 584.65 / 897.0,
    avatarCenterXFraction: 514.25 / 1019.0,
    avatarCenterYFraction: 470.00 / 897.0,
  );

  /// Registry mapping all VIP tiers to their dedicated avatar frame assets.
  static const Map<VipTierType, VipAvatarFrameSpec> _specs = {
    VipTierType.rookie: rookie,
    VipTierType.bronze: bronze,
    VipTierType.silver: silver,
    VipTierType.royalGold: royalGold,
    VipTierType.imperialPlatinum: imperialPlatinum,
    VipTierType.diamond: diamond,
    VipTierType.amoraBlack: amoraBlack,
  };

  /// Returns the dedicated avatar frame spec for [tier].
  static VipAvatarFrameSpec forTier(VipTierType tier) {
    final direct = _specs[tier];
    if (direct != null) return direct;
    for (int i = tier.index; i >= 0; i--) {
      final candidate = _specs[VipTierType.values[i]];
      if (candidate != null) return candidate;
    }
    return rookie;
  }
}

/// Backend-ready helper that resolves a user's VIP tier from backend profile
/// attributes, wallet attributes, or coin thresholds.
class VipTierResolver {
  VipTierResolver._();

  static const backendKeys = <String>[
    'vipTier',
    'vip_tier',
    'vipStatus',
    'vip_status',
    'vipLevel',
    'vip_level',
    'tier',
  ];

  /// Extracts a raw VIP tier string/number from a backend document map if set.
  static String? readRawTier(Map<String, dynamic>? data) {
    if (data == null || data.isEmpty) return null;
    for (final key in backendKeys) {
      final val = data[key];
      if (val == null) continue;
      final s = val.toString().trim();
      if (s.isNotEmpty) return s;
    }
    return null;
  }

  /// Parses an explicit tier field from [data], or returns `null` if absent.
  static VipTierType? fromDocumentData(Map<String, dynamic>? data) {
    if (data == null || data.isEmpty) return null;
    for (final key in backendKeys) {
      final parsed = VipTierType.tryParse(data[key]);
      if (parsed != null) return parsed;
    }
    return null;
  }

  /// Resolves the active VIP tier using this priority order:
  /// 1. [explicitOverride] (manual override / test / local preview)
  /// 2. Explicit tier on [wallet?.vipTier] (from Appwrite wallet doc)
  /// 3. Explicit tier field on [profileData] (`vipTier`, `vip_tier`, etc.)
  /// 4. Threshold check on wallet coins (`wallet?.coinBalance` by default,
  ///    or switch to `wallet?.lifetimeSpent` here if backend calculates VIP
  ///    from cumulative spend).
  static VipTierType resolve({
    VipTierType? explicitOverride,
    Map<String, dynamic>? profileData,
    WalletState? wallet,
    int? coinBalance,
  }) {
    if (explicitOverride != null) return explicitOverride;

    final walletTier = VipTierType.tryParse(wallet?.vipTier);
    if (walletTier != null) return walletTier;

    final profileTier = fromDocumentData(profileData);
    if (profileTier != null) return profileTier;

    final effectiveCoins = coinBalance ?? wallet?.coinBalance ?? 0;
    return VipTierType.fromCoins(effectiveCoins);
  }
}

/// Optional app-wide override that backend sync services or tests can set to
/// preview or force a specific VIP tier immediately.
final vipTierOverrideProvider = StateProvider<VipTierType?>((ref) => null);

/// Live wallet state used for client-side VIP threshold evaluation when no
/// explicit `vipTier` field is set on the backend user/wallet document.
final vipWalletStateProvider = FutureProvider<WalletState?>((ref) async {
  ref.watch(walletRefreshTickProvider);
  ref.watch(myProfileProvider);
  if (!sl.isRegistered<WalletRepository>()) {
    // Allow Riverpod overrides in widget tests even when GetIt is empty.
    try {
      return await ref.watch(walletRepositoryProvider).loadWallet();
    } catch (_) {
      return null;
    }
  }
  try {
    return await ref.watch(walletRepositoryProvider).loadWallet();
  } catch (_) {
    return null;
  }
});

/// Resolved VIP tier for the currently signed-in user.
final currentVipTierProvider = Provider<VipTierType>((ref) {
  final overrideTier = ref.watch(vipTierOverrideProvider);
  final profile = ref.watch(myProfileProvider);
  final walletAsync = ref.watch(vipWalletStateProvider);
  return VipTierResolver.resolve(
    explicitOverride: overrideTier,
    profileData: profile?.data,
    wallet: walletAsync.valueOrNull,
  );
});
