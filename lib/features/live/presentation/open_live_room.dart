import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/injector.dart';
import '../data/live_repository.dart';
import 'live_mini_player_service.dart';
import 'live_providers.dart';
import 'live_room_screen.dart';

Future<void> openLiveRoomById(
  BuildContext context,
  WidgetRef ref,
  String roomId, {
  bool hostInvited = false,
}) async {
  if (roomId.isEmpty) return;
  try {
    final room = await ref.read(liveRepositoryProvider).getRoom(roomId);
    if (!context.mounted) return;
    if (!room.isLive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('That live has ended.')),
      );
      return;
    }
    LiveMiniPlayerService.instance.close();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LiveRoomScreen(
          room: room,
          isHost: false,
          hostInvited: hostInvited,
        ),
      ),
    );
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open that live.')),
    );
  }
}

Future<void> openLiveRoomByIdFromNav(
  NavigatorState nav,
  String roomId, {
  bool hostInvited = false,
}) async {
  if (roomId.isEmpty) return;
  try {
    final room = await sl<LiveRepository>().getRoom(roomId);
    if (!room.isLive) return;
    LiveMiniPlayerService.instance.close();
    nav.push(
      MaterialPageRoute(
        builder: (_) => LiveRoomScreen(
          room: room,
          isHost: false,
          hostInvited: hostInvited,
        ),
      ),
    );
  } catch (_) {}
}
