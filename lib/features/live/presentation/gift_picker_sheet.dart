import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_icons.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../data/live_repository.dart';

/// In-room gift panel. A modal sheet over ZEGO platform views crashes Android.
class GiftPickerPanel extends StatelessWidget {
  final List<LiveGift> gifts;
  final ValueChanged<LiveGift> onPick;
  final VoidCallback onClose;
  final List<CoinRacer> racers;
  final String? selectedRacerId;
  final String? myUserId;
  final ValueChanged<String>? onSelectRacer;

  const GiftPickerPanel({
    super.key,
    required this.gifts,
    required this.onPick,
    required this.onClose,
    this.racers = const [],
    this.selectedRacerId,
    this.myUserId,
    this.onSelectRacer,
  });

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return Material(
      color: Colors.transparent,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: GestureDetector(
              onTap: onClose,
              behavior: HitTestBehavior.opaque,
              child: SizedBox.expand(),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onVerticalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) > 100) {
                onClose();
              }
            },
            onVerticalDragUpdate: (details) {
              if ((details.primaryDelta ?? 0) > 8) {
                onClose();
              }
            },
            child: Container(
              height: MediaQuery.sizeOf(context).height * 0.42,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              decoration: BoxDecoration(
                color: vox.card,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onClose,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      alignment: Alignment.center,
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: vox.border,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(CupertinoIcons.gift_fill, color: AppColors.brandPrimary),
                      const SizedBox(width: 8),
                      Text(
                        'Send a gift',
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: vox.ink,
                        ),
                      ),
                    ],
                  ),
                SizedBox(height: 14),
                if (racers.isNotEmpty) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Gift a battler',
                      style: TextStyle(
                        color: vox.muted,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final r in racers)
                          if (r.userId != myUserId)
                            Padding(
                              padding: EdgeInsets.only(right: 8),
                              child: TapBounce(
                                onTap: () => onSelectRacer?.call(r.userId),
                                child: Container(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(99),
                                    color: selectedRacerId == r.userId
                                        ? AppColors.brandPrimary
                                        : vox.inputFill,
                                  ),
                                  child: Text(
                                    r.displayName,
                                    style: TextStyle(
                                      color: selectedRacerId == r.userId
                                          ? Colors.white
                                          : vox.ink,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12),
                ],
                Builder(
                  builder: (context) {
                    final displayGifts = gifts.isNotEmpty ? gifts : _defaultFallbackGifts;
                    return Expanded(
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (notification) {
                          if (notification is OverscrollNotification &&
                              notification.overscroll < -6) {
                            onClose();
                            return true;
                          }
                          if (notification is ScrollUpdateNotification &&
                              notification.metrics.pixels <= 0 &&
                              (notification.scrollDelta ?? 0) < -8) {
                            onClose();
                            return true;
                          }
                          return false;
                        },
                        child: GridView.builder(
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          shrinkWrap: true,
                          itemCount: displayGifts.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 0.82,
                          ),
                        itemBuilder: (_, i) {
                          final g = displayGifts[i];
                          final color = _hex(g.color);
                          return TapBounce(
                            onTap: () => onPick(g),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 4, horizontal: 2),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (g.emoji.startsWith('http'))
                                    Image.network(
                                      g.emoji,
                                      width: 38,
                                      height: 38,
                                      fit: BoxFit.contain,
                                      errorBuilder: (c, e, s) =>
                                          Icon(CupertinoIcons.gift_fill, size: 28, color: color),
                                    )
                                  else
                                    Icon(CupertinoIcons.gift_fill, size: 28, color: color),
                                  const SizedBox(height: 4),
                                  Text(
                                    g.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: vox.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (g.coinCost > 0) ...[
                                        const AmoraCoinIcon(size: 10),
                                        const SizedBox(width: 3),
                                      ],
                                      Text(
                                        g.coinCost == 0 ? 'Free' : '${g.coinCost}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.brandPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                  },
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

Color _hex(String raw) {
  var h = raw.replaceAll('#', '');
  if (h.length == 6) h = 'FF$h';
  final n = int.tryParse(h, radix: 16);
  return n == null ? AppColors.brandPrimary : Color(n);
}

final List<LiveGift> _defaultFallbackGifts = [
  LiveGift(
    id: 'g_star',
    name: 'Star',
    emoji: 'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Star/3D/star_3d.png',
    coinCost: 0,
    color: '#FFD700',
  ),
  LiveGift(
    id: 'g_heart',
    name: 'Heart',
    emoji: 'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Heart%20suit/3D/heart_suit_3d.png',
    coinCost: 8,
    color: '#FF2D55',
  ),
  LiveGift(
    id: 'g_icecream',
    name: 'Ice Cream',
    emoji: 'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Ice%20cream/3D/ice_cream_3d.png',
    coinCost: 39,
    color: '#FF9500',
  ),
  LiveGift(
    id: 'g_strawberry',
    name: 'Strawberry',
    emoji: 'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Strawberry/3D/strawberry_3d.png',
    coinCost: 59,
    color: '#FF3B30',
  ),
  LiveGift(
    id: 'g_party',
    name: 'Party',
    emoji: 'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Party%20popper/3D/party_popper_3d.png',
    coinCost: 79,
    color: '#AF52DE',
  ),
  LiveGift(
    id: 'g_rose',
    name: 'Rose',
    emoji: 'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Rose/3D/rose_3d.png',
    coinCost: 99,
    color: '#FF2D55',
  ),
  LiveGift(
    id: 'g_fire',
    name: 'Fire',
    emoji: 'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Fire/3D/fire_3d.png',
    coinCost: 149,
    color: '#FF9500',
  ),
  LiveGift(
    id: 'g_trophy',
    name: 'Trophy',
    emoji: 'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Trophy/3D/trophy_3d.png',
    coinCost: 199,
    color: '#FFCC00',
  ),
  LiveGift(
    id: 'g_crown',
    name: 'Crown',
    emoji: 'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Crown/3D/crown_3d.png',
    coinCost: 499,
    color: '#FFD700',
  ),
  LiveGift(
    id: 'g_diamond',
    name: 'Diamond',
    emoji: 'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Gem%20stone/3D/gem_stone_3d.png',
    coinCost: 799,
    color: '#5856D6',
  ),
  LiveGift(
    id: 'g_rocket',
    name: 'Rocket',
    emoji: 'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Rocket/3D/rocket_3d.png',
    coinCost: 999,
    color: '#007AFF',
  ),
  LiveGift(
    id: 'g_ring',
    name: 'Ring',
    emoji: 'https://raw.githubusercontent.com/microsoft/fluentui-emoji/main/assets/Ring/3D/ring_3d.png',
    coinCost: 1499,
    color: '#FFD700',
  ),
];

