import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../data/wallet_repository.dart';
import 'wallet_providers.dart';

/// Shared Pay-in history for every account.
class PayInHistoryTab extends ConsumerStatefulWidget {
  const PayInHistoryTab({super.key});

  @override
  ConsumerState<PayInHistoryTab> createState() => _PayInHistoryTabState();
}

class _PayInHistoryTabState extends ConsumerState<PayInHistoryTab> {
  List<WalletTransaction> _txns = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    try {
      final all = await ref.read(walletRepositoryProvider).loadTransactions(limit: 80);
      final filtered = all.where((t) {
        if (!t.isPayIn) return false;
        return t.type == 'purchase' ||
            t.type == 'call_credit' ||
            t.type == 'message_credit' ||
            t.type == 'chat_credit' ||
            t.type == 'bonus' ||
            t.type == 'admin_adjust';
      }).toList();
      if (!mounted) return;
      setState(() => _txns = filtered);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(walletRefreshTickProvider, (prev, next) {
      if (prev == next) return;
      _refresh();
    });
    final vox = context.amoraliv;
    if (_loading) return AmoraLivTxnShimmer();
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Text(
            'Coins added from purchases, gifts, chats, and referrals.',
            style: TextStyle(
              color: vox.subtle,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          if (_txns.isEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
              decoration: BoxDecoration(
                color: vox.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: vox.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFA22CC).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(Icons.inbox_rounded,
                        color: Color(0xFFFA22CC), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'No pay-in history yet',
                      style: TextStyle(
                        color: vox.subtle,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            ..._txns.map((t) => _row(t, vox)),
        ],
      ),
    );
  }

  Widget _row(WalletTransaction t, AmoraLivColors vox) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AmoraLivCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFFA22CC).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.arrow_downward_rounded,
                color: Color(0xFFFA22CC),
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.displayTitle,
                    style: TextStyle(
                      color: vox.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  if (t.note != null &&
                      t.note!.trim().isNotEmpty &&
                      t.type == 'bonus') ...[
                    const SizedBox(height: 2),
                    Text(
                      t.note!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: vox.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  Text(
                    t.createdAt.toLocal().toString().split('.').first,
                    style: TextStyle(color: vox.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            Text(
              '+${t.coins}',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: Color(0xFF10B981),
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
