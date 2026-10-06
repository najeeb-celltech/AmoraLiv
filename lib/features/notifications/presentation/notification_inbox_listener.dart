import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/di/injector.dart';
import '../../../core/env/app_env.dart';
import '../../wallet/presentation/wallet_providers.dart';
import 'unread_notifications_provider.dart';

/// Keeps the bell unread dot live via Appwrite Realtime on `notifications`.
class NotificationInboxListener extends ConsumerStatefulWidget {
  final Widget child;
  const NotificationInboxListener({super.key, required this.child});

  @override
  ConsumerState<NotificationInboxListener> createState() =>
      _NotificationInboxListenerState();
}

class _NotificationInboxListenerState
    extends ConsumerState<NotificationInboxListener> {
  RealtimeSubscription? _sub;
  String? _myId;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      final svc = sl<AppwriteService>();
      _myId = (await svc.account.get()).$id;
      // Ensure provider is created so the bridge is attached.
      ref.read(unreadNotificationsProvider);
      _sub = svc.realtime.subscribe([
        'databases.${AppEnv.databaseId}.collections.${AppEnv.notificationsCollection}.documents',
      ]);
      _sub!.stream.listen(_onEvent);
      await ref.read(unreadNotificationsProvider.notifier).refresh();
    } catch (_) {}
  }

  void _onEvent(RealtimeMessage msg) {
    if (_myId == null) return;
    final payload = msg.payload;
    final userId = payload['userId'] as String?;
    if (userId != _myId) return;

    final isCreate = msg.events.any((e) => e.endsWith('.create'));
    final isUpdate = msg.events.any((e) => e.endsWith('.update'));
    if (!isCreate && !isUpdate) return;

    // Refresh from source of truth so mark-as-read also clears the dot.
    ref.read(unreadNotificationsProvider.notifier).refresh();

    // Referral / purchase / payout inbox events mean wallet balances changed.
    if (isCreate) {
      final type = payload['type'] as String? ?? '';
      if (type == 'referral_bonus' ||
          type == 'referral_joined' ||
          type == 'purchase_success' ||
          type == 'payout_update') {
        ref.read(walletRefreshTickProvider.notifier).state++;
      }
    }
  }

  @override
  void dispose() {
    _sub?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
