import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../../chat/presentation/chat_thread_screen.dart';
import '../../live/presentation/open_live_room.dart';
import '../../wallet/presentation/wallet_screen.dart';
import '../../social/presentation/post_viewer_sheet.dart';
import '../../social/presentation/profile_view_screen.dart';
import '../../social/presentation/social_providers.dart';
import '../data/notifications_repository.dart';
import 'referral_celebration_sheet.dart';
import 'unread_notifications_provider.dart';

final _repoProvider =
    Provider<NotificationsRepository>((_) => sl<NotificationsRepository>());

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});
  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  static const _pageSize = 12;
  List<VoxNotification> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _openingId;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _refresh();
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_hasMore || _loadingMore || _loading) return;
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 400) {
      _loadMore();
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _hasMore = true;
    });
    try {
      final list = await ref.read(_repoProvider).list(limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _items = list;
        _hasMore = list.length >= _pageSize;
      });
      ref.read(unreadNotificationsProvider.notifier).refresh();
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _items.isEmpty) return;
    setState(() => _loadingMore = true);
    try {
      final extra = await ref.read(_repoProvider).list(
            limit: _pageSize,
            cursor: _items.last.id,
          );
      if (!mounted) return;
      final seen = _items.map((n) => n.id).toSet();
      final add = extra.where((n) => seen.add(n.id)).toList();
      setState(() {
        _items = [..._items, ...add];
        _hasMore = add.length >= _pageSize;
      });
    } catch (_) {
      if (mounted) setState(() => _hasMore = false);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _onTap(VoxNotification n) async {
    if (_openingId != null) return;
    setState(() => _openingId = n.id);

    // Mark read locally first so the unread dot clears immediately.
    if (n.readAt == null) {
      final idx = _items.indexWhere((x) => x.id == n.id);
      if (idx >= 0) {
        setState(() {
          _items[idx] = VoxNotification(
            id: n.id,
            type: n.type,
            title: n.title,
            body: n.body,
            createdAt: n.createdAt,
            readAt: DateTime.now(),
            actorId: n.actorId,
            actorName: n.actorName,
            actorAvatarFileId: n.actorAvatarFileId,
            actorAvatarUrl: n.actorAvatarUrl,
            postId: n.postId,
            threadId: n.threadId,
            senderId: n.senderId,
            commentId: n.commentId,
            data: n.data,
          );
        });
      }
      try {
        await ref.read(_repoProvider).markRead(n.id);
        ref.read(unreadNotificationsProvider.notifier).refresh();
      } catch (_) {}
    }

    try {
      if (n.type == 'referral_joined' || n.type == 'referral_welcome') {
        await _openReferralCelebration(n);
      } else if (n.opensPost) {
        await _openPost(n);
      } else if (n.opensChat) {
        await _openChat(n);
      } else if (n.opensProfile) {
        await _openProfile(n);
      } else if (n.opensLive) {
        await _openLive(n);
      } else {
        await _showDetailSheet(n);
      }
    } finally {
      if (mounted) setState(() => _openingId = null);
    }
  }

  Future<void> _openReferralCelebration(VoxNotification n) async {
    final data = n.data;
    final coins = int.tryParse('${data['coins'] ?? 0}') ?? 0;
    final pct = int.tryParse('${data['pct'] ?? 0}') ?? 0;
    final fromName = (data['fromName'] as String?)?.trim() ??
        (n.actorName.trim().isNotEmpty ? n.actorName.trim() : null);
    final openWallet = await showReferralCelebrationSheet(
      context,
      kind: n.type == 'referral_joined'
          ? ReferralCelebrationKind.referrerJoined
          : ReferralCelebrationKind.joinerWelcome,
      title: n.title,
      body: n.body ?? '',
      fromName: fromName,
      coins: coins,
      pct: pct,
    );
    if (!mounted || !openWallet) return;
    Navigator.of(context).pop();
    if (!mounted) return;
    await openWalletScreen(context, ref);
  }

  Future<void> _openPost(VoxNotification n) async {
    final post =
        await ref.read(socialRepositoryProvider).fetchPost(n.postId);
    if (!mounted) return;
    if (post == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('This post is no longer available.')),
      );
      return;
    }
    await showPostViewer(
      context,
      post: post,
      focusComments: n.type == 'new_comment',
      onToggleLike: (before) =>
          ref.read(socialRepositoryProvider).toggleLike(before),
    );
  }

  Future<void> _openChat(VoxNotification n) async {
    final otherId = n.senderId.isNotEmpty ? n.senderId : n.actorId;
    if (otherId.isEmpty) {
      await _showDetailSheet(n);
      return;
    }
    final name = n.actorName.isNotEmpty
        ? n.actorName
        : (n.title.trim().isNotEmpty ? n.title.trim() : 'Chat');
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ChatThreadScreen(
        otherAuthId: otherId,
        otherDisplayName: name,
      ),
    ));
  }

  Future<void> _openProfile(VoxNotification n) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ProfileViewScreen(
        authId: n.actorId,
        displayName: n.actorName.isNotEmpty ? n.actorName : 'AmoraLiv user',
      ),
    ));
  }

  Future<void> _openLive(VoxNotification n) async {
    final roomId = (n.data['roomId'] as String?) ?? '';
    await openLiveRoomById(context, ref, roomId, hostInvited: true);
  }

  Future<void> _showDetailSheet(VoxNotification n) async {
    final vox = context.amoraliv;
    final color = _colorFor(n.type);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Material(
              color: vox.card,
              borderRadius: BorderRadius.circular(22),
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: vox.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    SizedBox(height: 18),
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(_iconFor(n.type), size: 20, color: color),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                n.title,
                                style: TextStyle(
                                  color: vox.ink,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                timeago.format(n.createdAt),
                                style: TextStyle(
                                  color: vox.muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if ((n.body ?? '').isNotEmpty) ...[
                      SizedBox(height: 16),
                      Text(
                        n.body!,
                        style: TextStyle(
                          color: vox.subtle,
                          fontSize: 15,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        style: TextButton.styleFrom(
                          backgroundColor: AppColors.brandIndigo,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          'Close',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'incoming_call':
        return LucideIcons.phone;
      case 'new_message':
        return LucideIcons.messageCircle;
      case 'new_like':
        return LucideIcons.heart;
      case 'new_comment':
        return LucideIcons.messageSquare;
      case 'new_follow':
        return LucideIcons.userPlus;
      case 'insufficient_coins':
        return LucideIcons.triangleAlert;
      case 'purchase_success':
        return LucideIcons.coins;
      case 'admin':
        return LucideIcons.megaphone;
      case 'report_response':
        return LucideIcons.shieldCheck;
      case 'referral_bonus':
      case 'referral_joined':
        return CupertinoIcons.gift_fill;
      case 'referral_welcome':
        return LucideIcons.wallet;
      case 'live_invite':
        return LucideIcons.radio;
      default:
        return LucideIcons.bell;
    }
  }

  Color _colorFor(String type) {
    switch (type) {
      case 'new_like':
        return AppColors.brandPink;
      case 'new_comment':
        return AppColors.brandIndigo;
      case 'new_follow':
        return AppColors.brandCyan;
      case 'purchase_success':
        return AppColors.brandTeal;
      case 'admin':
        return AppColors.brandCyan;
      case 'report_response':
        return AppColors.brandPink;
      case 'referral_bonus':
      case 'referral_joined':
        return AppColors.brandTeal;
      case 'live_invite':
        return AppColors.brandPrimary;
      case 'referral_welcome':
        return AppColors.brandIndigo;
      default:
        return AppColors.brandIndigo;
    }
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Notifications',
          style: TextStyle(color: vox.ink, fontWeight: FontWeight.w900),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        foregroundColor: vox.ink,
        elevation: 0,
        leadingWidth: amoraAppBarLeadingWidth(context),
        leading: AmoraLivBackButton(),
      ),
      body: _loading
          ? AmoraLivListShimmer()
          : RefreshIndicator(
              color: AppColors.brandTeal,
              onRefresh: _refresh,
              child: _items.isEmpty
                  ? ListView(
                      children: [
                        Padding(
                          padding: EdgeInsets.all(48),
                          child: Center(
                            child: Text(
                              'No notifications yet.',
                              style: TextStyle(color: vox.muted),
                            ),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      controller: _scroll,
                      padding: EdgeInsets.fromLTRB(12, 4, 12, 24),
                      itemCount: _items.length + (_loadingMore ? 1 : 0),
                      separatorBuilder: (_, _) => SizedBox(height: 6),
                      itemBuilder: (_, i) {
                        if (i >= _items.length) {
                          return Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.2),
                              ),
                            ),
                          );
                        }
                        final n = _items[i];
                        final unread = n.readAt == null;
                        final color = _colorFor(n.type);
                        final opening = _openingId == n.id;
                        return Material(
                          color: unread
                              ? color.withValues(
                                  alpha: context.isDark ? 0.10 : 0.06)
                              : vox.card,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: opening ? null : () => _onTap(n),
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(12, 12, 12, 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _AvatarWithBadge(
                                    avatarUrl: n.actorAvatarUrl,
                                    name: n.actorName.isNotEmpty
                                        ? n.actorName
                                        : n.title,
                                    badgeIcon: _iconFor(n.type),
                                    badgeColor: color,
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          n.title,
                                          style: TextStyle(
                                            color: vox.ink,
                                            fontWeight: unread
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        if ((n.body ?? '').isNotEmpty) ...[
                                          SizedBox(height: 3),
                                          Text(
                                            n.body!,
                                            style: TextStyle(
                                              color: vox.subtle,
                                              fontSize: 13.5,
                                              height: 1.3,
                                            ),
                                          ),
                                        ],
                                        SizedBox(height: 6),
                                        Text(
                                          timeago.format(n.createdAt,
                                              locale: 'en_short'),
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: vox.muted,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (opening)
                                    Padding(
                                      padding: EdgeInsets.only(left: 8, top: 4),
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    )
                                  else if (unread)
                                    Padding(
                                      padding: EdgeInsets.only(
                                          left: 8, top: 6),
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: AppColors.brandPink,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}

class _AvatarWithBadge extends StatelessWidget {
  final String avatarUrl;
  final String name;
  final IconData badgeIcon;
  final Color badgeColor;

  const _AvatarWithBadge({
    required this.avatarUrl,
    required this.name,
    required this.badgeIcon,
    required this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();

    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: badgeColor.withValues(alpha: 0.12),
              border: Border.all(
                color: context.amoraliv.border,
                width: 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: avatarUrl.isNotEmpty
                ? CachedNetworkImage(
                    imageUrl: avatarUrl,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => _Initials(initial: initial),
                  )
                : _Initials(initial: initial),
          ),
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: badgeColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  width: 2,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(badgeIcon, size: 10, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  final String initial;
  const _Initials({required this.initial});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        initial,
        style: TextStyle(
          color: context.amoraliv.ink,
          fontWeight: FontWeight.w900,
          fontSize: 18,
        ),
      ),
    );
  }
}
