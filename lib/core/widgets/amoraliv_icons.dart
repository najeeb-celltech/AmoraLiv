import 'package:flutter/material.dart';

/// App-wide Leaderboard Icon matching the uploaded reference design (3 podium bars).
class AmoraLeaderboardIcon extends StatelessWidget {
  final double size;
  final Color? color;

  const AmoraLeaderboardIcon({
    super.key,
    this.size = 24.0,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        color ?? IconTheme.of(context).color ?? Colors.white;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        size: Size(size, size),
        painter: _LeaderboardIconPainter(color: effectiveColor),
      ),
    );
  }
}

class _LeaderboardIconPainter extends CustomPainter {
  final Color color;

  const _LeaderboardIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    // Normalizing coordinates matching the uploaded reference:
    // Left bar (medium): ~65% height
    // Center bar (tallest): 100% of bar height
    // Right bar (shortest): ~55% height
    // All bars aligned on the bottom baseline
    final baseline = h * 0.81;
    final barWidth = w * 0.23;
    final gap = w * 0.07;
    final radius = Radius.circular(w * 0.02);

    // Center Bar (tallest)
    final centerLeft = (w - barWidth) / 2.0;
    final centerTop = h * 0.06;
    final centerRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(centerLeft, centerTop, centerLeft + barWidth, baseline),
      radius,
    );
    canvas.drawRRect(centerRect, paint);

    // Left Bar (medium height)
    final leftLeft = centerLeft - gap - barWidth;
    final leftTop = h * 0.31;
    final leftRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(leftLeft, leftTop, leftLeft + barWidth, baseline),
      radius,
    );
    canvas.drawRRect(leftRect, paint);

    // Right Bar (shortest)
    final rightLeft = centerLeft + barWidth + gap;
    final rightTop = h * 0.40;
    final rightRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(rightLeft, rightTop, rightLeft + barWidth, baseline),
      radius,
    );
    canvas.drawRRect(rightRect, paint);
  }

  @override
  bool shouldRepaint(covariant _LeaderboardIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// App-wide Notification Bell Icon matching the uploaded reference design.
class AmoraNotificationIcon extends StatelessWidget {
  final double size;
  final Color? color;

  const AmoraNotificationIcon({
    super.key,
    this.size = 24.0,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        color ?? IconTheme.of(context).color ?? Colors.white;

    return Icon(
      Icons.notifications_none,
      size: size,
      color: effectiveColor,
    );
  }
}

/// App-wide Gold Coin Icon matching the app's consistent gold coin design.
class AmoraCoinIcon extends StatelessWidget {
  final double size;

  const AmoraCoinIcon({
    super.key,
    this.size = 15.0,
  });

  @override
  Widget build(BuildContext context) {
    final innerSize = (size * 0.4).clamp(3.5, size - 2.0);
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFFFFC700),
      ),
      child: Center(
        child: Container(
          width: innerSize,
          height: innerSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFE6A800),
              width: (size * 0.08).clamp(0.6, 1.2),
            ),
          ),
        ),
      ),
    );
  }
}

