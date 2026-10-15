import 'package:flutter/material.dart';

import 'live_auth_widgets.dart';

/// Horizontal live-room tiles — Tango/Bigo discovery energy, not couple photos.
class LiveRoomsMarquee extends StatelessWidget {
  const LiveRoomsMarquee({super.key});

  static const rooms = <_LiveRoom>[
    _LiveRoom('assets/images/live/live_host_01.jpg', 'Aisha', '2.4k', 'Talk'),
    _LiveRoom('assets/images/live/live_host_02.jpg', 'Arjun', '1.8k', 'Music'),
    _LiveRoom('assets/images/live/live_host_03.jpg', 'Mei', '3.1k', 'DJ'),
    _LiveRoom('assets/images/live/live_host_04.jpg', 'Noah', '980', 'Jam'),
    _LiveRoom('assets/images/live/live_host_05.jpg', 'Zara', '4.2k', 'Chat'),
    _LiveRoom('assets/images/live/live_host_06.jpg', 'Dev', '1.2k', 'Play'),
  ];

  @override
  Widget build(BuildContext context) {
    final top = rooms;
    final bottom = [...rooms.reversed];

    return LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        final rowH = ((h - 12) / 2).clamp(108.0, 168.0);
        return ClipRect(
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (rect) => LinearGradient(
              colors: [
                Colors.transparent,
                Colors.white,
                Colors.white,
                Colors.transparent,
              ],
              stops: [0.0, 0.08, 0.92, 1.0],
            ).createShader(rect),
            child: Column(
              children: [
                Expanded(
                  child: _MarqueeRow(
                    rooms: top,
                    reverse: false,
                    height: rowH,
                    duration: Duration(seconds: 26),
                  ),
                ),
                SizedBox(height: 12),
                Expanded(
                  child: _MarqueeRow(
                    rooms: bottom,
                    reverse: true,
                    height: rowH,
                    duration: Duration(seconds: 32),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LiveRoom {
  final String asset;
  final String name;
  final String viewers;
  final String tag;
  const _LiveRoom(this.asset, this.name, this.viewers, this.tag);
}

class _MarqueeRow extends StatefulWidget {
  final List<_LiveRoom> rooms;
  final bool reverse;
  final double height;
  final Duration duration;

  const _MarqueeRow({
    required this.rooms,
    required this.reverse,
    required this.height,
    required this.duration,
  });

  @override
  State<_MarqueeRow> createState() => _MarqueeRowState();
}

class _MarqueeRowState extends State<_MarqueeRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardW = widget.height * 0.72;
    const gap = 12.0;
    final itemExtent = cardW + gap;
    final loopWidth = itemExtent * widget.rooms.length;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = widget.reverse ? (1 - _controller.value) : _controller.value;
        final dx = -t * loopWidth;
        return OverflowBox(
          maxWidth: double.infinity,
          alignment: Alignment.centerLeft,
          child: Transform.translate(
            offset: Offset(dx, 0),
            child: Row(
              children: [
                for (var pass = 0; pass < 2; pass++)
                  for (final room in widget.rooms)
                    Padding(
                      padding: EdgeInsets.only(right: gap),
                      child: _LiveTile(
                        room: room,
                        width: cardW,
                        height: widget.height,
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LiveTile extends StatelessWidget {
  final _LiveRoom room;
  final double width;
  final double height;

  const _LiveTile({
    required this.room,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: [
          BoxShadow(
            color: Color(0xFFFA22CC).withValues(alpha: 0.18),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            room.asset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => ColoredBox(
              color: Color(0xFF1C1A2A),
              child: Icon(Icons.videocam_rounded, color: Colors.white38, size: 32),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xCC07060F)],
                stops: [0.45, 1],
              ),
            ),
          ),
          Positioned(
            left: 8,
            top: 8,
            child: LivePulseBadge(),
          ),
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.remove_red_eye_rounded,
                    size: 10.5,
                    color: Colors.white,
                    shadows: const [
                      Shadow(color: Colors.black26, blurRadius: 2),
                    ],
                  ),
                  SizedBox(width: 3),
                  Text(
                    room.viewers,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w400,
                      shadows: const [
                        Shadow(color: Colors.black26, blurRadius: 2),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                Text(
                  room.tag,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
