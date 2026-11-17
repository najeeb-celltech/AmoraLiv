import 'package:flutter/material.dart';

import '../../../core/di/injector.dart';
import '../../live/data/live_repository.dart';
import '../../live/presentation/live_mini_player_service.dart';
import '../../live/presentation/live_room_screen.dart';
import '../../social/presentation/profile_view_screen.dart';
import '../data/chat_repository.dart';

bool _isOpeningChatUserTarget = false;

/// Navigates to [LiveRoomScreen] when the user is live (pink ring shown),
/// or to [ProfileViewScreen] otherwise.
Future<void> openChatUserLiveOrProfile(
  BuildContext context, {
  required String authId,
  required String displayName,
  String? avatarUrl,
  String? assetAvatar,
  bool? isLive,
}) async {
  final callerRoute = ModalRoute.of(context);
  if (callerRoute != null && !callerRoute.isCurrent) return;
  if (_isOpeningChatUserTarget) return;
  _isOpeningChatUserTarget = true;
  try {
    final userIsLive = isLive ?? ChatRepository.isUserLive(authId);
    final resolvedAsset = (assetAvatar != null && assetAvatar.isNotEmpty)
        ? assetAvatar
        : ChatRepository.assetAvatarFor(authId);
    final resolvedUrl = (avatarUrl != null && avatarUrl.isNotEmpty)
        ? avatarUrl
        : ChatRepository.avatarForMock(authId);

    if (!userIsLive) {
      final profileAvatar = (resolvedAsset != null && resolvedAsset.isNotEmpty)
          ? resolvedAsset
          : resolvedUrl;
      final navFuture = Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ProfileViewScreen(
            authId: authId,
            displayName: displayName,
            avatarUrl: profileAvatar,
          ),
        ),
      );
      _isOpeningChatUserTarget = false;
      await navFuture;
      return;
    }

    LiveRoom? targetRoom;
    if (!ChatRepository.useMockChatData && sl.isRegistered<LiveRepository>()) {
      try {
        final res = await sl<LiveRepository>()
            .listRooms(limit: 20)
            .timeout(const Duration(seconds: 2));
        for (final r in res.rooms) {
          if (!r.isLive) continue;
          if (r.hostId == authId ||
              (displayName.isNotEmpty &&
                  r.hostName.toLowerCase() == displayName.toLowerCase())) {
            targetRoom = r;
            break;
          }
        }
      } catch (_) {}
    }

    targetRoom ??= _buildFallbackLiveRoom(
      authId: authId,
      displayName: displayName,
      assetAvatar: resolvedAsset,
      avatarUrl: resolvedUrl,
    );

    if (!context.mounted) return;
    if (callerRoute != null && !callerRoute.isCurrent) return;
    LiveMiniPlayerService.instance.close();
    final navigator = Navigator.of(context);
    late final PageRoute<void> route;
    route = PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (_, _, _) => LiveRoomScreen(
        room: targetRoom!,
        isHost: false,
        fastExitOnBack: true,
        onBack: () {
          if (!route.isActive) return;
          if (route.isCurrent && navigator.canPop()) {
            navigator.pop();
          } else {
            navigator.removeRoute(route);
          }
        },
      ),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: Curves.easeOut,
        ),
        child: child,
      ),
    );
    final navFuture = navigator.push(route);
    _isOpeningChatUserTarget = false;
    await navFuture;
  } finally {
    _isOpeningChatUserTarget = false;
  }
}

LiveRoom _buildFallbackLiveRoom({
  required String authId,
  required String displayName,
  String? assetAvatar,
  String? avatarUrl,
}) {
  final effectiveAvatar = (assetAvatar != null && assetAvatar.isNotEmpty)
      ? assetAvatar
      : (avatarUrl ?? '');
  final isRemote = effectiveAvatar.startsWith('http://') ||
      effectiveAvatar.startsWith('https://');
  final safeName = displayName.isNotEmpty ? displayName : 'Creator';
  final seed = safeName.hashCode.abs();
  return LiveRoom(
    id: 'chat_live_${authId.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_')}',
    hostId: authId,
    hostName: safeName,
    hostAvatarFileId: isRemote ? effectiveAvatar : '',
    avatarAsset: (!isRemote && effectiveAvatar.isNotEmpty)
        ? effectiveAvatar
        : null,
    assetFallback: effectiveAvatar.isNotEmpty ? effectiveAvatar : null,
    title: '$safeName\u2019s Live',
    mode: 'solo',
    status: 'live',
    zegoRoomId: '',
    viewerCount: 640 + (seed % 1400),
    coHostIds: const [],
    startedAt: DateTime.now()
        .subtract(const Duration(minutes: 12))
        .toIso8601String(),
    diamondCount: 4800 + (seed % 8500),
  );
}
