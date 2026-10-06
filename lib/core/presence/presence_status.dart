import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'presence_service.dart';

/// Canonical presence shown on avatars and labels.
enum PresenceKind {
  online,
  busy,
  offline;

  Color get dotColor {
    switch (this) {
      case PresenceKind.online:
        return const Color(0xFF22C55E); // green
      case PresenceKind.busy:
        return const Color(0xFFEF4444); // red
      case PresenceKind.offline:
        return const Color(0xFF9CA3AF); // grey
    }
  }

  String get label {
    switch (this) {
      case PresenceKind.online:
        return 'Online';
      case PresenceKind.busy:
        return 'Busy';
      case PresenceKind.offline:
        return 'Offline';
    }
  }

  /// Prefer explicit [presenceStatus], fall back to [lastActiveAt] freshness.
  static PresenceKind resolve({
    String? presenceStatus,
    DateTime? lastActiveAt,
    DateTime? now,
  }) {
    final status = (presenceStatus ?? '').trim().toLowerCase();
    final onlineByTime = PresenceService.isOnline(lastActiveAt, now: now);

    if (status == 'busy') {
      // Busy only counts while still fresh; stale busy → offline.
      if (lastActiveAt == null || onlineByTime) return PresenceKind.busy;
      return PresenceKind.offline;
    }
    if (status == 'online') {
      return onlineByTime ? PresenceKind.online : PresenceKind.offline;
    }
    if (status == 'offline') return PresenceKind.offline;

    // Legacy profiles without presenceStatus.
    return onlineByTime ? PresenceKind.online : PresenceKind.offline;
  }
}

/// Border color for avatar rings — subtle match to status.
Color presenceRingColor(PresenceKind kind) {
  switch (kind) {
    case PresenceKind.online:
      return const Color(0xFF22C55E);
    case PresenceKind.busy:
      return const Color(0xFFEF4444);
    case PresenceKind.offline:
      return AppColors.brandIndigo.withValues(alpha: 0.35);
  }
}
