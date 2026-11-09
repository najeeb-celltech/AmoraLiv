import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../data/live_repository.dart';

const _goldHi = Color(0xFFFFF3BE);
const _gold = Color(0xFFFFD264);
const _goldMid = Color(0xFFE09A12);
const _goldDeep = Color(0xFF7A4F00);
const _shell = Color(0xFF120C05);
const _onGold = Color(0xFF3A2400);
const _marker = 32.0;

/// Left-side battle HUD: one shared race track. Avatars are the markers.
class CoinRaceBoard extends StatelessWidget {
  final CoinRace race;
  final String myUserId;
  final bool onStage;
  final bool joining;
  final String Function(String? fileId)? avatarUrl;
  final String hostId;
  final String hostAvatarFileId;
  final VoidCallback? onJoin;
  final VoidCallback? onStartNew;
  final ValueChanged<CoinRacer>? onGiftRacer;
  final ValueChanged<CoinRacer>? onOpenProfile;

  const CoinRaceBoard({
    super.key,
    required this.race,
    required this.myUserId,
    required this.onStage,
    this.joining = false,
    this.avatarUrl,
    this.hostId = '',
    this.hostAvatarFileId = '',
    this.onJoin,
    this.onStartNew,
    this.onGiftRacer,
    this.onOpenProfile,
  });

  String _photo(CoinRacer r) {
    final id = r.avatarFileId.isNotEmpty
        ? r.avatarFileId
        : (r.userId == hostId ? hostAvatarFileId : '');
    if (id.isEmpty || avatarUrl == null) return '';
    return avatarUrl!(id);
  }

  @override
  Widget build(BuildContext context) {
    final ranked = [...race.racers]..sort((a, b) => b.coins.compareTo(a.coins));
    final denom = math.max(race.targetCoins, math.max(1, race.maxCoins));
    final canJoin = onStage && race.isActive && !race.isRacer(myUserId);
    final ended = race.isEnded;
    final visible = ranked.take(4).toList();
    final extra = ranked.length - visible.length;
    final width = MediaQuery.sizeOf(context).width * 0.70;

    return SizedBox(
      width: width,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3B2810), _shell],
          ),
          border: Border.all(color: _gold.withValues(alpha: 0.55)),
          boxShadow: [
            BoxShadow(
              color: context.amoraliv.ink.withValues(alpha: 0.45),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: EdgeInsets.fromLTRB(8, 6, 8, 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _Header(
                  seconds: race.remaining().inSeconds,
                  active: race.isActive,
                  ended: ended,
                  target: race.targetCoins,
                ),
                SizedBox(height: 8),
                _RaceTrack(
                  racers: visible,
                  photos: {for (final r in visible) r.userId: _photo(r)},
                  denom: denom,
                  myUserId: myUserId,
                  winnerId: race.winnerId,
                  ended: ended,
                  onOpenProfile: onOpenProfile,
                  onGiftRacer: race.isActive ? onGiftRacer : null,
                ),
                if (extra > 0)
                  Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text(
                      '+$extra more',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _gold.withValues(alpha: 0.7),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (canJoin)
                  _GoldButton(
                    label: joining ? 'Joining…' : 'Join battle',
                    onTap: joining ? null : onJoin,
                  ),
                if (ended && onStage && onStartNew != null)
                  _GoldButton(label: 'New battle', onTap: onStartNew),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int seconds;
  final bool active;
  final bool ended;
  final int target;

  const _Header({
    required this.seconds,
    required this.active,
    required this.ended,
    required this.target,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 18,
      child: Row(
        children: [
          const _CoinDot(size: 10),
          SizedBox(width: 4),
          Text(
            'BATTLE',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Roboto',
              color: _goldHi,
              fontWeight: FontWeight.w800,
              fontSize: 10,
              letterSpacing: 0.8,
              height: 1,
            ),
          ),
          SizedBox(width: 4),
          Text(
            '/$target',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _gold.withValues(alpha: 0.65),
              fontWeight: FontWeight.w700,
              fontSize: 9,
              height: 1,
            ),
          ),
          Spacer(),
          if (active) _TimerPill(seconds: seconds),
          if (ended) ...[
            if (active) SizedBox(width: 6),
            const _WinPill(),
          ],
        ],
      ),
    );
  }
}

class _TimerPill extends StatelessWidget {
  final int seconds;
  const _TimerPill({required this.seconds});

  @override
  Widget build(BuildContext context) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    final urgent = seconds <= 10;
    return Container(
      height: 16,
      padding: EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: urgent ? Color(0x33F43F5E) : Colors.black26,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: urgent
              ? Color(0xFFFDA4AF)
              : _gold.withValues(alpha: 0.4),
        ),
      ),
      child: Text(
        '$m:$s',
        style: TextStyle(
          color: urgent ? Color(0xFFFDA4AF) : _goldHi,
          fontWeight: FontWeight.w800,
          fontSize: 10,
          height: 1,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _WinPill extends StatelessWidget {
  const _WinPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 16,
      padding: EdgeInsets.symmetric(horizontal: 7),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        gradient: LinearGradient(colors: [_goldHi, _goldMid]),
      ),
      child: Text(
        'WINNER',
        style: TextStyle(
          color: _onGold,
          fontWeight: FontWeight.w900,
          fontSize: 8.5,
          height: 1,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _GoldButton({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 6),
      child: TapBounce(
        onTap: onTap,
        child: Container(
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_goldHi, _gold, _goldMid],
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: _onGold,
              fontWeight: FontWeight.w800,
              fontSize: 11,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}

/// One gold lane. Each battler's avatar is a runner on that lane.
class _RaceTrack extends StatelessWidget {
  final List<CoinRacer> racers;
  final Map<String, String> photos;
  final int denom;
  final String myUserId;
  final String winnerId;
  final bool ended;
  final ValueChanged<CoinRacer>? onOpenProfile;
  final ValueChanged<CoinRacer>? onGiftRacer;

  const _RaceTrack({
    required this.racers,
    required this.photos,
    required this.denom,
    required this.myUserId,
    required this.winnerId,
    required this.ended,
    this.onOpenProfile,
    this.onGiftRacer,
  });

  @override
  Widget build(BuildContext context) {
    final lead = racers.isEmpty
        ? 0.0
        : (racers.first.coins / denom).clamp(0.0, 1.0);
    // Trail first so the leader paints on top.
    final order = racers.reversed.toList();

    return SizedBox(
      height: 62,
      child: LayoutBuilder(
        builder: (context, box) {
          final lane = box.maxWidth;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 18,
                child: _Lane(progress: lead),
              ),
              Positioned(
                right: 0,
                top: 10,
                child: Icon(
                  Iconsax.flag,
                  size: 16,
                  color: _gold.withValues(alpha: 0.95),
                ),
              ),
              for (var i = 0; i < order.length; i++)
                _Runner(
                  key: ValueKey(order[i].userId),
                  racer: order[i],
                  photoUrl: photos[order[i].userId] ?? '',
                  progress: (order[i].coins / denom).clamp(0.0, 1.0),
                  laneWidth: lane,
                  stackIndex: i,
                  stackTotal: order.length,
                  isMe: order[i].userId == myUserId,
                  crowned: ended
                      ? order[i].userId == winnerId
                      : racers.isNotEmpty &&
                          order[i].userId == racers.first.userId &&
                          racers.first.coins > 0,
                  onOpenProfile: onOpenProfile == null
                      ? null
                      : () => onOpenProfile!(order[i]),
                  onGift: onGiftRacer == null || order[i].userId == myUserId
                      ? null
                      : () => onGiftRacer!(order[i]),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Lane extends StatelessWidget {
  final double progress;
  const _Lane({required this.progress});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 10,
      width: double.infinity,
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0)),
          duration: Duration(milliseconds: 560),
          curve: Curves.easeOutCubic,
          builder: (_, value, _) => CustomPaint(
            painter: _LanePainter(progress: value),
          ),
        ),
      ),
    );
  }
}

class _LanePainter extends CustomPainter {
  final double progress;
  const _LanePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final track = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(99),
    );
    canvas.drawRRect(track, Paint()..color = Color(0x99000000));

    // Dashed lane markings.
    final dash = Paint()
      ..color = _goldDeep.withValues(alpha: 0.55)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    const step = 8.0;
    final midY = size.height / 2;
    for (var x = 4.0; x < size.width - 4; x += step) {
      canvas.drawLine(Offset(x, midY), Offset(x + 3.5, midY), dash);
    }

    final filled = progress.clamp(0.0, 1.0);
    if (filled <= 0 || size.width <= 0) return;
    final width = math.max(8.0, size.width * filled);
    final fillRect = Rect.fromLTWH(0, 0, width, size.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(fillRect, Radius.circular(99)),
      Paint()
        ..shader = LinearGradient(
          colors: [_goldMid, _gold, _goldHi],
        ).createShader(fillRect),
    );
  }

  @override
  bool shouldRepaint(covariant _LanePainter old) => old.progress != progress;
}

class _Runner extends StatefulWidget {
  final CoinRacer racer;
  final String photoUrl;
  final double progress;
  final double laneWidth;
  final int stackIndex;
  final int stackTotal;
  final bool isMe;
  final bool crowned;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onGift;

  const _Runner({
    super.key,
    required this.racer,
    required this.photoUrl,
    required this.progress,
    required this.laneWidth,
    required this.stackIndex,
    required this.stackTotal,
    required this.isMe,
    required this.crowned,
    this.onOpenProfile,
    this.onGift,
  });

  @override
  State<_Runner> createState() => _RunnerState();
}

class _RunnerState extends State<_Runner> with SingleTickerProviderStateMixin {
  late double _from = widget.progress;
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 420),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 1.22), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.22, end: 1), weight: 60),
  ]).animate(CurvedAnimation(parent: _pop, curve: Curves.easeOut));

  @override
  void didUpdateWidget(covariant _Runner oldWidget) {
    super.didUpdateWidget(oldWidget);
    _from = oldWidget.progress;
    if (widget.racer.coins > oldWidget.racer.coins) {
      HapticFeedback.lightImpact();
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  String get _initials {
    final parts = widget.racer.displayName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'A';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final travel = math.max(0.0, widget.laneWidth - _marker);
    final bump = widget.stackTotal <= 1
        ? 0.0
        : (widget.stackIndex - (widget.stackTotal - 1) / 2) * 5;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: _from, end: widget.progress.clamp(0.0, 1.0)),
      duration: Duration(milliseconds: 560),
      curve: Curves.easeOutCubic,
      builder: (_, value, child) {
        return Positioned(
          left: travel * value,
          top: bump,
          child: child!,
        );
      },
      child: ScaleTransition(
        scale: _scale,
        child: SizedBox(
          width: _marker,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: widget.onOpenProfile ?? widget.onGift,
                child: _Face(
                  photoUrl: widget.photoUrl,
                  initials: _initials,
                  crowned: widget.crowned,
                ),
              ),
              SizedBox(height: 2),
              Text(
                widget.isMe ? 'You' : widget.racer.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 8,
                  height: 1,
                ),
              ),
              Text(
                '${widget.racer.coins}',
                maxLines: 1,
                style: TextStyle(
                  color: _goldHi,
                  fontWeight: FontWeight.w800,
                  fontSize: 8,
                  height: 1.1,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Face extends StatelessWidget {
  final String photoUrl;
  final String initials;
  final bool crowned;

  const _Face({
    required this.photoUrl,
    required this.initials,
    required this.crowned,
  });

  Widget get _fallback => ColoredBox(
        color: Color(0xFF231704),
        child: Center(
          child: Text(
            initials,
            style: TextStyle(
              color: _goldHi,
              fontWeight: FontWeight.w800,
              fontSize: 10,
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 26,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: crowned ? _goldHi : _gold,
            width: crowned ? 2 : 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: _goldMid.withValues(alpha: crowned ? 0.55 : 0.28),
              blurRadius: crowned ? 8 : 4,
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(1.4),
          child: ClipOval(
            child: photoUrl.isEmpty
                ? _fallback
                : CachedNetworkImage(
                    imageUrl: photoUrl,
                    fit: BoxFit.cover,
                    placeholder: (_, _) => _fallback,
                    errorWidget: (_, _, _) => _fallback,
                  ),
          ),
        ),
      ),
    );
  }
}

class _CoinDot extends StatelessWidget {
  final double size;
  const _CoinDot({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_goldHi, _gold, _goldMid, _goldDeep],
          ),
        ),
        child: Align(
          alignment: Alignment(-0.35, -0.4),
          child: SizedBox.square(
            dimension: size * 0.3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0x99FFFFFF),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// In-stack start sheet (not a modal).
class CoinRaceStartPanel extends StatefulWidget {
  final VoidCallback onClose;
  final void Function(int durationSec, int targetCoins)? onSetBattle;
  final Future<void> Function(int durationSec, int targetCoins)? onStart;
  final int initialDuration;
  final int initialTarget;

  const CoinRaceStartPanel({
    super.key,
    required this.onClose,
    this.onSetBattle,
    this.onStart,
    this.initialDuration = 300,
    this.initialTarget = 500,
  });

  @override
  State<CoinRaceStartPanel> createState() => _CoinRaceStartPanelState();
}

class _CoinRaceStartPanelState extends State<CoinRaceStartPanel> {
  late int _duration;
  late int _target;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _duration = widget.initialDuration;
    _target = widget.initialTarget;
  }

  Future<void> _go() async {
    if (widget.onSetBattle != null) {
      widget.onSetBattle!(_duration, _target);
      return;
    }
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onStart?.call(_duration, _target);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _formatChipLabel(int s) {
    if (s == 60) return '60s';
    if (s == 90) return '90s';
    if (s == 120) return '2m';
    if (s == 180) return '3m';
    if (s == 300) return '5m';
    if (s >= 60 && s % 60 == 0) return '${s ~/ 60}m';
    return '${s}s';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0F0E17),
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Center(
              child: Text(
                'Set Battle',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Roboto',
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'Set your battle duration and target goal. When you tap Battle, the battle will start with this duration.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 13,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Time',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in [60, 90, 120, 180, 300])
                  _ChipPick(
                    label: _formatChipLabel(s),
                    selected: _duration == s,
                    onTap: () => setState(() => _duration = s),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Target coins',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final n in [200, 500, 1000, 2000])
                  _ChipPick(
                    label: '$n',
                    selected: _target == n,
                    onTap: () => setState(() => _target = n),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.brandPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _busy ? null : _go,
                child: Text(
                  widget.onSetBattle != null
                      ? 'Set battle'
                      : (_busy ? 'Starting…' : 'Start battle'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipPick extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ChipPick({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return TapBounce(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.brandPrimary
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected
                ? AppColors.brandPrimary
                : Colors.white.withValues(alpha: 0.16),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white.withValues(alpha: 0.85),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
