import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../data/live_repository.dart';

/// In-room host search. A modal sheet over ZEGO platform views crashes Android.
class HostInvitePanel extends StatefulWidget {
  final LiveRepository repo;
  final String roomId;
  final Set<String> alreadyOnStage;
  final ValueChanged<LiveUserHit> onInvited;
  final VoidCallback onClose;

  const HostInvitePanel({
    super.key,
    required this.repo,
    required this.roomId,
    required this.alreadyOnStage,
    required this.onInvited,
    required this.onClose,
  });

  @override
  State<HostInvitePanel> createState() => _HostInvitePanelState();
}

class _HostInvitePanelState extends State<HostInvitePanel> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  bool _loading = false;
  String? _error;
  String _invitingId = '';
  List<LiveUserHit> _hits = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onQueryChanged(String raw) {
    _debounce?.cancel();
    final q = raw.trim();
    if (q.isEmpty) {
      setState(() {
        _hits = const [];
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() => _loading = true);
    _debounce = Timer(const Duration(milliseconds: 280), () => _search(q));
  }

  Future<void> _search(String q) async {
    try {
      final hits = await widget.repo.searchUsers(q);
      if (!mounted || _ctrl.text.trim() != q) return;
      setState(() {
        _hits = hits;
        _error = null;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || _ctrl.text.trim() != q) return;
      setState(() {
        _error = 'Could not search people.';
        _loading = false;
      });
    }
  }

  Future<void> _invite(LiveUserHit u) async {
    if (_invitingId.isNotEmpty) return;
    if (widget.alreadyOnStage.contains(u.authId)) return;
    setState(() => _invitingId = u.authId);
    try {
      await widget.repo.inviteToStage(widget.roomId, u.authId);
      if (!mounted) return;
      widget.onInvited(u);
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            msg.contains('stage_full')
                ? 'This live is full (4 people).'
                : 'Could not invite ${u.displayName}.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _invitingId = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return Material(
      color: Colors.transparent,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: GestureDetector(
              onTap: widget.onClose,
              behavior: HitTestBehavior.opaque,
              child: const SizedBox.expand(),
            ),
          ),
          Container(
            height: MediaQuery.sizeOf(context).height * 0.48,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            decoration: BoxDecoration(
              color: vox.card,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Column(
              children: [
                GestureDetector(
                  onTap: widget.onClose,
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: vox.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(Iconsax.user_search, color: AppColors.brandPrimary),
                    const SizedBox(width: 8),
                    Text(
                      'Invite to live',
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: vox.ink,
                      ),
                    ),
                    const Spacer(),
                    TapBounce(
                      onTap: widget.onClose,
                      child: Icon(Iconsax.close_circle, color: vox.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _ctrl,
                  focusNode: _focus,
                  onChanged: _onQueryChanged,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search people…',
                    prefixIcon: const Icon(Iconsax.search_normal_1, size: 20),
                    filled: true,
                    fillColor: vox.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(child: _body(vox)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(AmoraLivColors vox) {
    if (_loading) {
      return const AmoraLivListShimmer(rows: 5);
    }
    if (_error != null) {
      return Center(
        child: Text(_error!, style: TextStyle(color: vox.muted)),
      );
    }
    if (_ctrl.text.trim().isEmpty) {
      return Center(
        child: Text(
          'Find someone to invite onto your live.',
          style: TextStyle(color: vox.muted),
        ),
      );
    }
    if (_hits.isEmpty) {
      return Center(
        child: Text('No people match that name.', style: TextStyle(color: vox.muted)),
      );
    }
    return ListView.separated(
      itemCount: _hits.length,
      separatorBuilder: (_, _) => Divider(height: 1, color: vox.border),
      itemBuilder: (_, i) {
        final u = _hits[i];
        final onStage = widget.alreadyOnStage.contains(u.authId);
        final inviting = _invitingId == u.authId;
        final url = widget.repo.avatarUrl(u.avatarFileId);
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundImage: url.isNotEmpty ? CachedNetworkImageProvider(url) : null,
            child: url.isEmpty
                ? Text(
                    u.displayName.isNotEmpty ? u.displayName[0].toUpperCase() : '?',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  )
                : null,
          ),
          title: Text(
            u.displayName,
            style: TextStyle(color: vox.ink, fontWeight: FontWeight.w700),
          ),
          trailing: onStage
              ? Text('On stage', style: TextStyle(color: vox.muted, fontSize: 12))
              : FilledButton(
                  onPressed: inviting ? null : () => _invite(u),
                  child: Text(inviting ? '…' : 'Invite'),
                ),
        );
      },
    );
  }
}
