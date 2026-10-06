import 'package:flutter/material.dart';
import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:shimmer/shimmer.dart';


/// Theme-aware shimmer wrapper used across loading states.
class AmoraLivShimmer extends StatelessWidget {
  final Widget child;
  final Duration period;

  const AmoraLivShimmer({
    super.key,
    required this.child,
    this.period = const Duration(milliseconds: 1400),
  });

  static Color base(BuildContext context) => context.isDark
      ? Color(0xFF2A2740)
      : Color(0xFFE8E8ED);

  static Color highlight(BuildContext context) => context.isDark
      ? Color(0xFF3A3654)
      : Color(0xFFF7F7FA);

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: base(context),
      highlightColor: highlight(context),
      period: period,
      child: child,
    );
  }
}

/// Soft bone block used inside [AmoraLivShimmer].
class AmoraLivShimmerBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;

  const AmoraLivShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class AmoraLivShimmerCircle extends StatelessWidget {
  final double size;
  const AmoraLivShimmerCircle({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Generic centered page skeleton (replaces spinner [AmoraLivLoading]).
class AmoraLivPageShimmer extends StatelessWidget {
  final int rows;
  const AmoraLivPageShimmer({super.key, this.rows = 6});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 20, 16, 24),
      itemCount: rows,
      separatorBuilder: (_, _) => SizedBox(height: 10),
      itemBuilder: (_, _) => const _ChatCardBone(),
    );
  }
}

/// Shimmer for bones sitting on a colored gradient (wallet / earnings cards).
class AmoraLivOnAccentShimmer extends StatelessWidget {
  final Widget child;
  const AmoraLivOnAccentShimmer({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.white.withValues(alpha: 0.22),
      highlightColor: Colors.white.withValues(alpha: 0.55),
      period: Duration(milliseconds: 1400),
      child: child,
    );
  }
}

/// People / directory style skeleton (nearby strip + rows).
class AmoraLivPeopleShimmer extends StatelessWidget {
  const AmoraLivPeopleShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(0, 12, 0, 24),
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: AmoraLivShimmer(
            child: Row(
              children: [
                AmoraLivShimmerBox(width: 88, height: 16, radius: 8),
                Spacer(),
                AmoraLivShimmerBox(width: 72, height: 12, radius: 6),
              ],
            ),
          ),
        ),
        SizedBox(height: 14),
        SizedBox(
          height: 104,
          child: AmoraLivShimmer(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: NeverScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 14),
              itemCount: 6,
              separatorBuilder: (_, _) => SizedBox(width: 12),
              itemBuilder: (_, _) => SizedBox(
                width: 72,
                child: Column(
                  children: [
                    AmoraLivShimmerCircle(size: 66),
                    SizedBox(height: 8),
                    AmoraLivShimmerBox(width: 52, height: 10, radius: 6),
                  ],
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: 8),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: AmoraLivShimmer(
            child: AmoraLivShimmerBox(width: 150, height: 16, radius: 8),
          ),
        ),
        for (var i = 0; i < 3; i++) const _PersonCardBone(),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: AmoraLivShimmer(
            child: AmoraLivShimmerBox(width: 110, height: 16, radius: 8),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: AmoraLivShimmer(
            child: AmoraLivShimmerBox(height: 44, radius: 14),
          ),
        ),
        for (var i = 0; i < 4; i++) const _PersonCardBone(),
      ],
    );
  }
}

/// Own / other profile header + grid skeleton.
class AmoraLivProfileShimmer extends StatelessWidget {
  const AmoraLivProfileShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: AmoraLivAccountHubShimmer(),
    );
  }
}

/// Matches the own-account card (64px avatar + name + two action buttons).
class AmoraLivAccountHubShimmer extends StatelessWidget {
  const AmoraLivAccountHubShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AmoraLivShimmer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AmoraLivShimmer.base(context)),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AmoraLivShimmerCircle(size: 64),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AmoraLivShimmerBox(width: 140, height: 16, radius: 8),
                        SizedBox(height: 8),
                        AmoraLivShimmerBox(width: 88, height: 11, radius: 6),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14),
              AmoraLivShimmerBox(height: 12, radius: 6),
              SizedBox(height: 6),
              AmoraLivShimmerBox(width: 180, height: 12, radius: 6),
              SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: AmoraLivShimmerBox(height: 36, radius: 12)),
                  SizedBox(width: 8),
                  Expanded(child: AmoraLivShimmerBox(height: 36, radius: 12)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 3-column recent-posts placeholder used while extras load.
class AmoraLivPostsGridShimmer extends StatelessWidget {
  const AmoraLivPostsGridShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AmoraLivShimmer(
      child: GridView.builder(
        shrinkWrap: true,
        physics: NeverScrollableScrollPhysics(),
        itemCount: 6,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
        ),
        itemBuilder: (_, _) =>
            AmoraLivShimmerBox(height: double.infinity, radius: 10),
      ),
    );
  }
}

/// Compact notification / chat / history list skeleton.
class AmoraLivListShimmer extends StatelessWidget {
  final int rows;
  const AmoraLivListShimmer({super.key, this.rows = 8});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: rows,
      separatorBuilder: (_, _) => SizedBox(height: 10),
      itemBuilder: (_, _) => const _ChatCardBone(),
    );
  }
}

/// Wallet Buy tab: card bones in the same shimmer as coin packs.
class AmoraLivWalletShimmer extends StatelessWidget {
  const AmoraLivWalletShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return ListView(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Container(
          padding: EdgeInsets.fromLTRB(22, 22, 22, 22),
          decoration: BoxDecoration(
            color: vox.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: vox.border),
          ),
          child: AmoraLivShimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AmoraLivShimmerBox(width: 40, height: 40, radius: 12),
                    SizedBox(width: 12),
                    AmoraLivShimmerBox(width: 110, height: 14, radius: 7),
                  ],
                ),
                SizedBox(height: 16),
                AmoraLivShimmerBox(width: 128, height: 40, radius: 10),
                SizedBox(height: 12),
                AmoraLivShimmerBox(width: 168, height: 12, radius: 6),
              ],
            ),
          ),
        ),
        SizedBox(height: 24),
        AmoraLivShimmer(
          child: Row(
            children: [
              AmoraLivShimmerBox(width: 18, height: 18, radius: 6),
              SizedBox(width: 8),
              AmoraLivShimmerBox(width: 100, height: 16, radius: 8),
            ],
          ),
        ),
        SizedBox(height: 12),
        for (var i = 0; i < 4; i++) const _PackCardBone(),
      ],
    );
  }
}

/// Earnings / withdraw: teal balance card, KYC row, CTA, saved methods.
class AmoraLivEarningsShimmer extends StatelessWidget {
  const AmoraLivEarningsShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        AmoraLivShimmer(
          child: AmoraLivShimmerBox(width: 240, height: 14, radius: 7),
        ),
        SizedBox(height: 18),
        Container(
          padding: EdgeInsets.fromLTRB(22, 22, 22, 22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: AmoraLivOnAccentShimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AmoraLivShimmerBox(width: 40, height: 40, radius: 12),
                    SizedBox(width: 12),
                    AmoraLivShimmerBox(width: 140, height: 14, radius: 7),
                  ],
                ),
                SizedBox(height: 16),
                AmoraLivShimmerBox(width: 120, height: 40, radius: 10),
                SizedBox(height: 10),
                AmoraLivShimmerBox(width: 88, height: 14, radius: 7),
              ],
            ),
          ),
        ),
        SizedBox(height: 14),
        const _SurfaceCardBone(height: 72),
        SizedBox(height: 14),
        const _SurfaceCardBone(height: 52),
        SizedBox(height: 28),
        AmoraLivShimmer(
          child: AmoraLivShimmerBox(width: 140, height: 16, radius: 8),
        ),
        SizedBox(height: 12),
        const _SurfaceCardBone(height: 64),
        SizedBox(height: 10),
        const _SurfaceCardBone(height: 64),
      ],
    );
  }
}

/// Pay-in / transaction history cards.
class AmoraLivTxnShimmer extends StatelessWidget {
  final int rows;
  const AmoraLivTxnShimmer({super.key, this.rows = 8});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        AmoraLivShimmer(
          child: AmoraLivShimmerBox(width: 260, height: 12, radius: 6),
        ),
        SizedBox(height: 16),
        for (var i = 0; i < rows; i++) ...[
          const _TxnCardBone(),
          SizedBox(height: 8),
        ],
      ],
    );
  }
}

/// Live discover 2-column room cards.
class AmoraLivLiveShimmer extends StatelessWidget {
  const AmoraLivLiveShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: 6,
      itemBuilder: (_, _) => const _LiveCardBone(),
    );
  }
}

/// Chat thread bubbles.
class AmoraLivChatThreadShimmer extends StatelessWidget {
  const AmoraLivChatThreadShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _BubbleBone(mine: false, width: 180),
        SizedBox(height: 12),
        _BubbleBone(mine: true, width: 140),
        SizedBox(height: 12),
        _BubbleBone(mine: false, width: 220),
        SizedBox(height: 12),
        _BubbleBone(mine: true, width: 160),
        SizedBox(height: 12),
        _BubbleBone(mine: false, width: 120),
        SizedBox(height: 12),
        _BubbleBone(mine: true, width: 200),
      ],
    );
  }
}

class _SurfaceCardBone extends StatelessWidget {
  final double height;
  const _SurfaceCardBone({required this.height});

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: vox.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: vox.border),
      ),
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: AmoraLivShimmer(
        child: Align(
          alignment: Alignment.centerLeft,
          child: AmoraLivShimmerBox(width: 180, height: 14, radius: 7),
        ),
      ),
    );
  }
}

class _ChatCardBone extends StatelessWidget {
  const _ChatCardBone();

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: vox.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: vox.border),
      ),
      child: AmoraLivShimmer(
        child: Row(
          children: [
            AmoraLivShimmerCircle(size: 48),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AmoraLivShimmerBox(width: 140, height: 14, radius: 7),
                  SizedBox(height: 8),
                  AmoraLivShimmerBox(height: 11, radius: 6),
                ],
              ),
            ),
            SizedBox(width: 8),
            AmoraLivShimmerBox(width: 36, height: 11, radius: 6),
          ],
        ),
      ),
    );
  }
}

class _PersonCardBone extends StatelessWidget {
  const _PersonCardBone();

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: Container(
        padding: EdgeInsets.fromLTRB(12, 12, 10, 12),
        decoration: BoxDecoration(
          color: vox.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: vox.border),
        ),
        child: AmoraLivShimmer(
          child: Row(
            children: [
              AmoraLivShimmerCircle(size: 52),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AmoraLivShimmerBox(width: 132, height: 14, radius: 7),
                    SizedBox(height: 8),
                    AmoraLivShimmerBox(width: 88, height: 11, radius: 6),
                  ],
                ),
              ),
              SizedBox(width: 6),
              AmoraLivShimmerBox(width: 64, height: 34, radius: 17),
            ],
          ),
        ),
      ),
    );
  }
}

class _PackCardBone extends StatelessWidget {
  const _PackCardBone();

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: vox.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: vox.border),
        ),
        child: AmoraLivShimmer(
          child: Row(
            children: [
              AmoraLivShimmerBox(width: 46, height: 46, radius: 14),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AmoraLivShimmerBox(width: 120, height: 14, radius: 7),
                    SizedBox(height: 8),
                    AmoraLivShimmerBox(width: 88, height: 11, radius: 6),
                  ],
                ),
              ),
              AmoraLivShimmerBox(width: 72, height: 36, radius: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _TxnCardBone extends StatelessWidget {
  const _TxnCardBone();

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: vox.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: vox.border),
      ),
      child: AmoraLivShimmer(
        child: Row(
          children: [
            AmoraLivShimmerBox(width: 38, height: 38, radius: 12),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AmoraLivShimmerBox(width: 140, height: 13, radius: 6),
                  SizedBox(height: 8),
                  AmoraLivShimmerBox(width: 88, height: 11, radius: 6),
                ],
              ),
            ),
            AmoraLivShimmerBox(width: 52, height: 14, radius: 7),
          ],
        ),
      ),
    );
  }
}

class _LiveCardBone extends StatelessWidget {
  const _LiveCardBone();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF2A1038),
                  Color(0xFF0B0A14),
                  Color(0xFF12304A),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x33000000),
                  Color(0x00000000),
                  Color(0xCC0B0A14),
                ],
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 10,
            child: AmoraLivOnAccentShimmer(
              child: Container(
                width: 52,
                height: 22,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: AmoraLivOnAccentShimmer(
              child: Container(
                width: 40,
                height: 22,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: AmoraLivOnAccentShimmer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AmoraLivShimmerBox(width: 96, height: 14, radius: 7),
                  SizedBox(height: 8),
                  AmoraLivShimmerBox(width: 72, height: 11, radius: 6),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BubbleBone extends StatelessWidget {
  final bool mine;
  final double width;
  const _BubbleBone({required this.mine, required this.width});

  @override
  Widget build(BuildContext context) {
    final bubble = AmoraLivShimmer(
      child: AmoraLivShimmerBox(width: width, height: 42, radius: 16),
    );
    if (mine) {
      return Align(alignment: Alignment.centerRight, child: bubble);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        AmoraLivShimmer(child: AmoraLivShimmerCircle(size: 28)),
        SizedBox(width: 8),
        bubble,
      ],
    );
  }
}

/// Soft brand splash under the wordmark (session boot).
class AmoraLivBootShimmer extends StatelessWidget {
  const AmoraLivBootShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return AmoraLivShimmer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AmoraLivShimmerBox(width: 140, height: 12, radius: 8),
          SizedBox(height: 10),
          AmoraLivShimmerBox(width: 90, height: 10, radius: 8),
        ],
      ),
    );
  }
}

