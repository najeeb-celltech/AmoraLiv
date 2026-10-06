import 'package:flutter/material.dart';

/// A simple, responsive click wrapper that executes taps without any bouncy or shaking animations.
class TapBounce extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;

  const TapBounce({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onTap : null,
      child: child,
    );
  }
}
