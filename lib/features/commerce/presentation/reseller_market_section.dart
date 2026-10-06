import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../chat/presentation/chat_thread_screen.dart';
import '../data/commerce_repository.dart';
import 'send_coins_sheet.dart';

class ResellerMarketSection extends ConsumerStatefulWidget {
  const ResellerMarketSection({super.key});

  @override
  ConsumerState<ResellerMarketSection> createState() =>
      _ResellerMarketSectionState();
}

class _ResellerMarketSectionState extends ConsumerState<ResellerMarketSection> {
  CommerceMe? _me;
  List<ResellerHit> _resellers = const [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = sl<CommerceRepository>();
      final me = await repo.mine();
      List<ResellerHit> list = const [];
      if (me.config.resellerEnabled) {
        list = await repo.listResellers();
      }
      if (!mounted) return;
      setState(() {
        _me = me;
        _resellers = list;
        _loaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _loaded = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    final vox = context.amoraliv;
    final me = _me;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Text(
          'Resellers',
          style: TextStyle(
            color: vox.ink,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Chat to agree a price, then the reseller sends coins from their stock.',
          style: TextStyle(color: vox.muted, fontSize: 12.5),
        ),
        if (me?.isReseller == true) ...[
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            onPressed: () => openSendCoinsSheet(context),
            icon: const Icon(Iconsax.send_2, size: 18),
            label: const Text('Send coins to a user'),
          ),
        ],
        const SizedBox(height: 10),
        if (_resellers.isEmpty)
          Text(
            'No resellers are available right now.',
            style: TextStyle(color: vox.muted, fontSize: 13),
          )
        else
          ..._resellers.map(
            (r) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                child: Text(
                  r.displayName.isNotEmpty ? r.displayName[0].toUpperCase() : '?',
                ),
              ),
              title: Text(r.displayName, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Reseller'),
              trailing: const Icon(Iconsax.message, size: 18),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ChatThreadScreen(
                      otherAuthId: r.authId,
                      otherDisplayName: r.displayName,
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
