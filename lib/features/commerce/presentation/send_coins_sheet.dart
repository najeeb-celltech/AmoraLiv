import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../wallet/presentation/wallet_providers.dart';
import '../data/commerce_repository.dart';

class SendCoinsSheet extends StatefulWidget {
  final String? presetUserId;
  final String? presetName;
  const SendCoinsSheet({super.key, this.presetUserId, this.presetName});

  @override
  State<SendCoinsSheet> createState() => _SendCoinsSheetState();
}

class _SendCoinsSheetState extends State<SendCoinsSheet> {
  final _search = TextEditingController();
  final _coins = TextEditingController();
  final _note = TextEditingController();
  Timer? _debounce;
  List<CommerceUserHit> _hits = const [];
  CommerceUserHit? _picked;
  bool _searching = false;
  bool _sending = false;
  CommerceConfig? _cfg;

  @override
  void initState() {
    super.initState();
    if (widget.presetUserId != null) {
      _picked = CommerceUserHit(
        authId: widget.presetUserId!,
        displayName: widget.presetName ?? 'AmoraLiv user',
        avatarFileId: '',
      );
    }
    sl<CommerceRepository>().mine().then((me) {
      if (mounted) setState(() => _cfg = me.config);
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _coins.dispose();
    _note.dispose();
    super.dispose();
  }

  void _onQuery(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), () async {
      if (q.trim().isEmpty) {
        if (mounted) setState(() => _hits = const []);
        return;
      }
      setState(() => _searching = true);
      try {
        final hits = await sl<CommerceRepository>().searchUsers(q);
        if (mounted) setState(() => _hits = hits);
      } catch (_) {
      } finally {
        if (mounted) setState(() => _searching = false);
      }
    });
  }

  Future<void> _send() async {
    final user = _picked;
    final n = int.tryParse(_coins.text.trim()) ?? 0;
    if (user == null || n < 1 || _sending) return;
    setState(() => _sending = true);
    try {
      await sl<CommerceRepository>().transfer(
        toUserId: user.authId,
        coins: n,
        note: _note.text.trim(),
      );
      WalletRefreshBridge.bump();
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Sent $n coins to ${user.displayName}.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final min = _cfg?.resellerMinTransfer ?? 50;
    final max = _cfg?.resellerMaxTransfer ?? 20000;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Send coins', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: vox.ink)),
          Text(
            'Range $min–$max coins. Daily cap ${_cfg?.resellerDailyLimit ?? 50000}.',
            style: TextStyle(color: vox.muted, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          if (_picked == null) ...[
            TextField(
              controller: _search,
              onChanged: _onQuery,
              decoration: const InputDecoration(
                hintText: 'Search a user',
                prefixIcon: Icon(Iconsax.search_normal_1, size: 18),
              ),
            ),
            const SizedBox(height: 8),
            if (_searching) const LinearProgressIndicator(minHeight: 2),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _hits.length,
                itemBuilder: (_, i) {
                  final u = _hits[i];
                  return ListTile(
                    dense: true,
                    title: Text(u.displayName),
                    onTap: () => setState(() => _picked = u),
                  );
                },
              ),
            ),
          ] else
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Iconsax.user),
              title: Text(_picked!.displayName, style: const TextStyle(fontWeight: FontWeight.w700)),
              trailing: widget.presetUserId == null
                  ? TextButton(
                      onPressed: () => setState(() => _picked = null),
                      child: const Text('Change'),
                    )
                  : null,
            ),
          TextField(
            controller: _coins,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: 'Coins ($min–$max)'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _note,
            decoration: const InputDecoration(labelText: 'Note (optional)'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _sending ? null : _send,
            child: Text(_sending ? 'Sending…' : 'Send coins'),
          ),
        ],
      ),
    );
  }
}

Future<bool> openSendCoinsSheet(
  BuildContext context, {
  String? toUserId,
  String? toName,
}) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.isDark
        ? context.amoraliv.card
        : Theme.of(context).scaffoldBackgroundColor,
    builder: (_) => SendCoinsSheet(presetUserId: toUserId, presetName: toName),
  );
  return ok == true;
}
