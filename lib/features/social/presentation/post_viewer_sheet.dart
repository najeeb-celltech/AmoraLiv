import 'package:appwrite/appwrite.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../core/moderation/ai_filtering_label.dart';
import '../../../core/moderation/moderation_copy.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../data/social_repository.dart';
import 'profile_view_screen.dart';
import 'social_providers.dart';

/// Centered post popup (tap photo or comment on a feed card).
Future<FeedPost?> showPostViewer(
  BuildContext context, {
  required FeedPost post,
  required Future<FeedPost> Function(FeedPost) onToggleLike,
  bool focusComments = false,
}) {
  return showGeneralDialog<FeedPost>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close post',
    barrierColor: Colors.black.withValues(alpha: 0.62),
    transitionDuration: Duration(milliseconds: 240),
    pageBuilder: (ctx, _, _) => _PostViewerPopup(
      post: post,
      onToggleLike: onToggleLike,
      focusComments: focusComments,
    ),
    transitionBuilder: (ctx, anim, _, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _PostViewerPopup extends ConsumerStatefulWidget {
  final FeedPost post;
  final Future<FeedPost> Function(FeedPost) onToggleLike;
  final bool focusComments;

  const _PostViewerPopup({
    required this.post,
    required this.onToggleLike,
    this.focusComments = false,
  });

  @override
  ConsumerState<_PostViewerPopup> createState() => _PostViewerPopupState();
}

class _PostViewerPopupState extends ConsumerState<_PostViewerPopup> {
  late FeedPost _post;
  final _text = TextEditingController();
  final _focus = FocusNode();
  List<PostComment> _comments = [];
  bool _loading = true;
  bool _sending = false;
  RealtimeSubscription? _commentSub;

  @override
  void initState() {
    super.initState();
    _post = widget.post;
    _load();
    _listenComments();
    if (widget.focusComments) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
  }

  void _listenComments() {
    try {
      _commentSub =
          ref.read(socialRepositoryProvider).subscribeComments(_post.id);
      _commentSub!.stream.listen((msg) {
        if (!mounted) return;
        final payload = msg.payload;
        final postId = payload['postId'] as String?;
        if (postId != null && postId != _post.id) return;
        final events = msg.events;
        if (events.any((e) => e.contains('.create'))) {
          final id = payload['\$id'] as String?;
          if (id == null) return;
          if (_comments.any((c) => c.id == id)) return;
          final c = PostComment(
            id: id,
            postId: _post.id,
            userId: (payload['userId'] as String?) ?? '',
            authorName: (payload['authorName'] as String?)?.trim().isNotEmpty ==
                    true
                ? (payload['authorName'] as String).trim()
                : 'AmoraLiv user',
            text: (payload['text'] as String?) ?? '',
            createdAt: (payload['\$createdAt'] as String?) ??
                DateTime.now().toIso8601String(),
            pendingModeration: true,
          );
          setState(() {
            _comments = [c, ..._comments];
            _post = _post.copyWith(commentCount: _comments.length);
          });
        } else if (events.any((e) => e.contains('.update'))) {
          final id = payload['\$id'] as String?;
          if (id == null) return;
          final text = (payload['text'] as String?) ?? '';
          setState(() {
            _comments = _comments
                .map((c) => c.id == id
                    ? c.copyWith(text: text, pendingModeration: false)
                    : c)
                .toList();
          });
        } else if (events.any((e) => e.contains('.delete'))) {
          final id = payload['\$id'] as String?;
          if (id == null) return;
          setState(() {
            _comments = _comments.where((c) => c.id != id).toList();
            _post = _post.copyWith(commentCount: _comments.length);
          });
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _commentSub?.close();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list =
          await ref.read(socialRepositoryProvider).fetchComments(_post.id);
      if (!mounted) return;
      setState(() {
        _comments = list;
        _post = _post.copyWith(commentCount: list.length);
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || _sending) return;
    _sending = true;
    final tempId = 'local_${DateTime.now().microsecondsSinceEpoch}';
    final optimistic = PostComment(
      id: tempId,
      postId: _post.id,
      userId: '',
      authorName: 'You',
      text: text,
      createdAt: DateTime.now().toIso8601String(),
      pendingModeration: true,
    );
    setState(() {
      _comments = [optimistic, ..._comments];
      _post = _post.copyWith(commentCount: _comments.length);
      _text.clear();
    });
    try {
      final result =
          await ref.read(socialRepositoryProvider).addComment(_post.id, text);
      if (!mounted) return;
      setState(() {
        _comments = [
          result.comment.copyWith(pendingModeration: true),
          ..._comments.where(
            (c) => c.id != tempId && c.id != result.comment.id,
          ),
        ];
        _post = _post.copyWith(
          commentCount: result.commentCount,
          likeCount: result.likeCount,
        );
      });
      Future<void>.delayed(Duration(seconds: 8), () {
        if (!mounted) return;
        setState(() {
          _comments = _comments
              .map((c) => c.id == result.comment.id
                  ? c.copyWith(pendingModeration: false)
                  : c)
              .toList();
        });
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _comments = _comments.where((c) => c.id != tempId).toList();
        _text.text = text;
        _text.selection = TextSelection.collapsed(offset: text.length);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(moderationBlockedMessage(e))),
      );
    } finally {
      _sending = false;
    }
  }

  Future<void> _like() async {
    final before = _post;
    setState(() {
      _post = _post.copyWith(
        liked: !_post.liked,
        likeCount:
            (_post.likeCount + (_post.liked ? -1 : 1)).clamp(0, 1 << 30),
      );
    });
    try {
      final reconciled = await widget.onToggleLike(before);
      if (mounted) setState(() => _post = reconciled);
    } catch (_) {
      if (mounted) setState(() => _post = before);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(socialRepositoryProvider);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final vox = context.amoraliv;
    final ink = vox.ink;
    final muted = vox.muted;
    final size = MediaQuery.sizeOf(context);

    return Material(
      color: Colors.transparent,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 24, 16, 24 + bottom),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 420,
              maxHeight: size.height * 0.88,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: vox.card,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brandPrimary.withValues(alpha: 0.18),
                    blurRadius: 32,
                    offset: Offset(0, 16),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(8, 8, 8, 6),
                      child: Row(
                        children: [
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _post.authorName,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'Roboto',
                                color: ink,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          TapBounce(
                            onTap: () => Navigator.pop(context, _post),
                            child: Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(Iconsax.close_circle,
                                  color: ink, size: 22),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      flex: 5,
                      child: CachedNetworkImage(
                        imageUrl:
                            repo.postImageUrl(_post.imageFileId, preview: false),
                        fit: BoxFit.cover,
                        width: double.infinity,
                        errorWidget: (_, _, _) =>
                            Container(color: AppColors.brandNight),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(14, 12, 14, 8),
                      child: Row(
                        children: [
                          _pill(
                            icon: Iconsax.heart,
                            label: '${_post.likeCount}',
                            active: _post.liked,
                            onTap: _like,
                          ),
                          SizedBox(width: 8),
                          _pill(
                            iconWidget: LiveCommentIcon(
                              size: 18,
                              color: vox.ink,
                            ),
                            label: '${_post.commentCount}',
                            onTap: () => _focus.requestFocus(),
                          ),
                        ],
                      ),
                    ),
                    if (_post.caption.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.fromLTRB(14, 0, 14, 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _post.caption,
                            style: TextStyle(
                              fontFamily: 'Roboto',
                              color: ink,
                              fontSize: 14,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ),
                    Divider(height: 1, color: vox.border),
                    Expanded(
                      child: _loading
                          ? AmoraLivListShimmer(rows: 6)
                          : _comments.isEmpty
                              ? Padding(
                                  padding: EdgeInsets.all(16),
                                  child: Text(
                                    'No comments yet. Say something.',
                                    style: TextStyle(
                                      fontFamily: 'Roboto',
                                      color: muted,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  padding:
                                      EdgeInsets.fromLTRB(14, 10, 14, 8),
                                  itemCount: _comments.length,
                                  itemBuilder: (_, i) =>
                                      _commentTile(_comments[i], ink, muted),
                                ),
                    ),
                    Container(
                      color: vox.card,
                      padding: EdgeInsets.fromLTRB(12, 8, 8, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _text,
                              focusNode: _focus,
                              style:
                                  TextStyle(color: ink, fontFamily: 'Roboto'),
                              cursorColor: AppColors.brandCyan,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _send(),
                              decoration: InputDecoration(
                                hintText: 'Add a comment…',
                                hintStyle: TextStyle(color: muted),
                                filled: true,
                                fillColor: vox.inputFill,
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(22),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 4),
                          TapBounce(
                            onTap: _send,
                            child: Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(Iconsax.send_2,
                                  color: AppColors.brandCyan, size: 22),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill({
    IconData? icon,
    Widget? iconWidget,
    required String label,
    required VoidCallback onTap,
    bool active = false,
  }) {
    final vox = context.amoraliv;
    final isDark = context.isDark;
    return TapBounce(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.10)
              : AppColors.brandDark.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget ??
                Icon(icon!,
                    size: 18,
                    color: active ? AppColors.brandPink : vox.ink),
            SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Roboto',
                color: vox.ink,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _commentTile(PostComment c, Color ink, Color muted) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        final userId = c.userId.isNotEmpty
            ? c.userId
            : 'user_${c.authorName.toLowerCase()}';
        final isFollowing =
            ref.read(followingMapProvider)[userId] ?? false;
        ref.read(followingMapProvider.notifier).seedStatus(userId, isFollowing);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProfileViewScreen(
              authId: userId,
              displayName: c.authorName.isNotEmpty ? c.authorName : 'Creator',
              initialFollowing: isFollowing,
            ),
          ),
        );
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.brandIndigo,
              child: Text(
                c.authorName.isEmpty
                    ? '?'
                    : c.authorName.characters.first.toUpperCase(),
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichText(
                    text: TextSpan(
                      style: TextStyle(
                        fontFamily: 'Roboto',
                        color: c.isSafetyNotice
                            ? Color(0xFFFBBF24)
                            : ink,
                        fontSize: 13.5,
                        height: 1.35,
                      ),
                      children: [
                        TextSpan(
                          text: '${c.authorName} ',
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        TextSpan(
                          text: c.isSafetyNotice
                              ? c.text.replaceFirst('[AmoraLiv Safety] ', '')
                              : c.text,
                        ),
                      ],
                    ),
                  ),
                  if (c.pendingModeration && !c.isSafetyNotice)
                    AiFilteringLabel(),
                  SizedBox(height: 3),
                  Text(
                    timeago.format(
                        DateTime.tryParse(c.createdAt) ?? DateTime.now()),
                    style: TextStyle(
                      fontFamily: 'Roboto',
                      color: muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
