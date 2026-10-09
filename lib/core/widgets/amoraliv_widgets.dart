import 'package:flutter/material.dart';
import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'amoraliv_shimmer.dart';

export 'amoraliv_shimmer.dart';

bool amoraUsesIosChrome(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}

/// Width for [AppBar.leading] so an iOS chevron + title is not clipped.
double amoraAppBarLeadingWidth(BuildContext context) =>
    amoraUsesIosChrome(context) ? 108 : 56;

/// Matching spacer when a centered title sits beside [AmoraLivBackButton].
double amoraBackSlotWidth(BuildContext context) =>
    amoraUsesIosChrome(context) ? 104 : 48;

/// Android: material back arrow. iOS: chevron + previous-screen title.
class AmoraLivBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Color? color;
  final String? previousTitle;
  final bool showIosLabel;
  final double? iconSize;
  final bool enabled;

  const AmoraLivBackButton({
    super.key,
    this.onPressed,
    this.color,
    this.previousTitle,
    this.showIosLabel = true,
    this.iconSize,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final ios = amoraUsesIosChrome(context);
    final ink = color ?? IconTheme.of(context).color ?? context.amoraliv.ink;
    final label = previousTitle ??
        MaterialLocalizations.of(context).backButtonTooltip;
    void pop() {
      if (onPressed != null) {
        onPressed!();
      } else {
        Navigator.maybePop(context);
      }
    }

    if (!ios) {
      return IconButton(
        tooltip: label,
        visualDensity: VisualDensity.compact,
        onPressed: enabled ? pop : null,
        icon: Icon(Icons.arrow_back, color: ink, size: iconSize ?? 24),
      );
    }

    return Tooltip(
      message: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? pop : null,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: EdgeInsets.fromLTRB(4, 10, 8, 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: ink,
                  size: iconSize ?? 18,
                ),
                if (showIosLabel) ...[
                  SizedBox(width: 3),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 88),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                        color: ink,
                        height: 1.1,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact Instagram-style top bar — single word title + trailing actions.
class IgAppBar extends StatelessWidget {
  final String title;
  final List<Widget> actions;
  final Widget? leading;
  final Widget? titleWidget;

  const IgAppBar({
    super.key,
    required this.title,
    this.actions = const [],
    this.leading,
    this.titleWidget,
  });

  @override
  Widget build(BuildContext context) {
    final ink = context.amoraliv.ink;
    return Padding(
      padding: EdgeInsets.fromLTRB(8, 6, 8, 4),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            ?leading,
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: leading == null ? 8 : 0),
                child: titleWidget ??
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: ink,
                      ),
                    ),
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}

/// A large, brand-styled screen header that mirrors the auth/onboarding hero
/// typography. Includes a subtitle, an optional gradient accent word, and a
/// horizontal action strip (typically Lucide-icon buttons).
class AmoraLivHeader extends StatelessWidget {
  final String title;
  final String? accentWord;
  final Color accentColor;
  final String? subtitle;
  final List<Widget> actions;

  const AmoraLivHeader({
    super.key,
    required this.title,
    this.accentWord,
    this.accentColor = AppColors.brandIndigo,
    this.subtitle,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final ink = context.amoraliv.ink;
    final subtle = context.amoraliv.subtle;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(
                      color: ink,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                      letterSpacing: -0.5,
                      fontFamily: 'Roboto',
                    ),
                    children: [
                      TextSpan(text: title),
                      if (accentWord != null) ...[
                        TextSpan(text: ' '),
                        TextSpan(
                            text: accentWord!,
                            style: TextStyle(color: accentColor)),
                      ],
                    ],
                  ),
                ),
              ),
              ...actions.map((a) =>
                  Padding(padding: EdgeInsets.only(left: 8), child: a)),
            ],
          ),
          if (subtitle != null) ...[
            SizedBox(height: 6),
            Text(
              subtitle!,
              style: TextStyle(
                color: subtle,
                fontSize: 15,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Circular icon-button using Lucide icons, in the "soft chip" style used across
/// the app.
class AmoraLivIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? tint;
  const AmoraLivIconButton(
      {super.key, required this.icon, this.onPressed, this.tooltip, this.tint});

  @override
  Widget build(BuildContext context) {
    final color = tint ?? AppColors.brandIndigo;
    final Widget child = Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 20, color: color),
    );
    final tap = Material(
      color: Colors.transparent,
      shape: CircleBorder(),
      clipBehavior: Clip.hardEdge,
      child: InkWell(
          onTap: onPressed, customBorder: CircleBorder(), child: child),
    );
    if (tooltip != null) return Tooltip(message: tooltip!, child: tap);
    return tap;
  }
}

/// Full-width pill CTA button — matches the signature pink-to-blue gradient.
class AmoraLivPillButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color? color;
  final Gradient? gradient;
  final bool loading;
  const AmoraLivPillButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.color,
    this.gradient,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final isPinkColor = color == const Color(0xFFFA22CC) ||
        color == const Color(0xFFFF3E6C) ||
        color == AppColors.brandPink ||
        color == const Color(0xFFFC4B77) ||
        color == const Color(0xFFFF2A55) ||
        color == const Color(0xFFFF2E93);
    final effectiveGradient = gradient ??
        (color != null && !isPinkColor
            ? null
            : const LinearGradient(
                colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ));
    final effectiveColor = color ?? const Color(0xFFFA22CC);
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: AppStyles.pillRadius,
        gradient: effectiveGradient,
        color: effectiveGradient == null ? effectiveColor : null,
        boxShadow: [
          AppStyles.glowShadow(const Color(0xFFFA22CC), blur: 18, alpha: 0.35)
        ],
      ),
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          shadowColor: Colors.transparent,
          elevation: 0,
          shape:
              const RoundedRectangleBorder(borderRadius: AppStyles.pillRadius),
        ),
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.4, color: Colors.white),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18),
                    const SizedBox(width: 8)
                  ],
                  Text(label,
                      style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3)),
                ],
              ),
      ),
    );
  }
}

/// Empty/error placeholder with a big soft icon + optional retry action.
class AmoraLivEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color color;
  const AmoraLivEmptyState({
    super.key,
    this.icon = LucideIcons.sparkles,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.color = AppColors.brandIndigo,
  });

  @override
  Widget build(BuildContext context) {
    final ink = context.amoraliv.ink;
    final subtle = context.amoraliv.subtle;
    return Padding(
      padding: EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: 0.16),
                  color.withValues(alpha: 0.04)
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Icon(icon, size: 44, color: color),
          ),
          SizedBox(height: 24),
          Text(title,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  fontFamily: 'Roboto')),
          if (subtitle != null) ...[
            SizedBox(height: 8),
            Text(subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(color: subtle, fontSize: 14.5, height: 1.4)),
          ],
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: 24),
            SizedBox(
              width: 220,
              child: AmoraLivPillButton(
                  label: actionLabel!, onPressed: onAction, color: color),
            ),
          ],
        ],
      ),
    );
  }
}

/// Card wrapper that matches the design language — soft border, rounded.
class AmoraLivCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? background;
  final BorderRadius? borderRadius;
  const AmoraLivCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.background,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final content = Container(
      decoration: BoxDecoration(
        color: background ?? vox.card,
        borderRadius: borderRadius ?? AppStyles.cardRadius,
        border: Border.all(color: vox.border, width: 1),
      ),
      padding: padding,
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      borderRadius: borderRadius ?? AppStyles.cardRadius,
      clipBehavior: Clip.hardEdge,
      child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius ?? AppStyles.cardRadius,
          child: content),
    );
  }
}

/// Full-page loading — soft shimmer skeleton (replaces the old spinner).
class AmoraLivLoading extends StatelessWidget {
  const AmoraLivLoading({super.key});
  @override
  Widget build(BuildContext context) => AmoraLivPageShimmer();
}

/// Standard application-wide Comment & Live Chat icon matching design specs.
class LiveCommentIcon extends StatelessWidget {
  final double size;
  final Color? color;
  final List<Shadow>? shadows;

  const LiveCommentIcon({
    super.key,
    this.size = 24,
    this.color,
    this.shadows,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.flip(
      flipX: true,
      child: Icon(
        LucideIcons.messageCircleMore,
        size: size,
        color: color,
        shadows: shadows,
      ),
    );
  }
}

