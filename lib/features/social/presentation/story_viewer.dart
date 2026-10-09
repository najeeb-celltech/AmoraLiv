import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../core/moderation/moderation_copy.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../data/social_repository.dart';
import 'story_insights_sheet.dart';

Future<void> showStoryViewer(
  BuildContext context, {
  required List<StoryRing> rings,
  required int initialRing,
  required SocialRepository repo,
  required Future<FeedPost> Function(FeedPost) onToggleLike,
  void Function(StoryRing ring)? onOpenProfile,
  void Function(String authorId)? onViewed,
  String? myAuthId,
}) {
  if (rings.isEmpty) return Future.value();
  return Navigator.of(context).push(
    PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black,
      pageBuilder: (_, _, _) => _StoryViewer(
        rings: rings,
        initialRing: initialRing.clamp(0, rings.length - 1),
        repo: repo,
        onToggleLike: onToggleLike,
        onOpenProfile: onOpenProfile,
        onViewed: onViewed,
        myAuthId: myAuthId,
      ),
      transitionsBuilder: (_, anim, _, child) => FadeTransition(
        opacity: anim,
        child: child,
      ),
    ),
  );
}

class _StoryViewer extends StatefulWidget {
  final List<StoryRing> rings;
  final int initialRing;
  final SocialRepository repo;
  final Future<FeedPost> Function(FeedPost) onToggleLike;
  final void Function(StoryRing ring)? onOpenProfile;
  final void Function(String authorId)? onViewed;
  final String? myAuthId;

  const _StoryViewer({
    required this.rings,
    required this.initialRing,
    required this.repo,
    required this.onToggleLike,
    this.onOpenProfile,
    this.onViewed,
    this.myAuthId,
  });

  @override
  State<_StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<_StoryViewer>
    with TickerProviderStateMixin {
  late final PageController _ringPage;
  late int _ringIndex;
  late int _itemIndex;
  late AnimationController _progress;
  bool _heartBurst = false;
  Timer? _tapTimer;
  final _comment = TextEditingController();
  final _commentFocus = FocusNode();
  bool _sendingComment = false;
  String? _myId;
  final Set<String> _recordedViews = {};
  StoryInsights? _insights;
  bool _insightsOpen = false;

  StoryRing get _ring => widget.rings[_ringIndex];
  FeedPost get _item => _ring.items[_itemIndex.clamp(0, _ring.items.length - 1)];
  bool get _isMine =>
      _myId != null && _myId!.isNotEmpty && _myId == _ring.authorId;

  @override
  void initState() {
    super.initState();
    _ringIndex = widget.initialRing;
    _itemIndex = 0;
    _myId = widget.myAuthId;
    _ringPage = PageController(initialPage: _ringIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onViewed?.call(widget.rings[_ringIndex].authorId);
      _bootstrap();
    });
    _progress = AnimationController(
      vsync: this,
      duration: Duration(seconds: 5),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _next();
      });
    _progress.forward();
    _commentFocus.addListener(() {
      if (_commentFocus.hasFocus) {
        _progress.stop();
      } else if (!_sendingComment && mounted) {
        _progress.forward();
      }
    });
  }

  @override
  void dispose() {
    _tapTimer?.cancel();
    _commentFocus.dispose();
    _comment.dispose();
    _progress.dispose();
    _ringPage.dispose();
    super.dispose();
  }

  void _restartProgress() {
    _progress
      ..duration = Duration(seconds: 5)
      ..forward(from: 0);
  }

  void _goTo(int ring, int item) {
    if (ring < 0 || ring >= widget.rings.length) {
      Navigator.pop(context);
      return;
    }
    final items = widget.rings[ring].items;
    if (items.isEmpty) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _ringIndex = ring;
      _itemIndex = item.clamp(0, items.length - 1);
    });
    widget.onViewed?.call(widget.rings[ring].authorId);
    _recordView();
    _prefetchInsights();
    if (_ringPage.hasClients && _ringPage.page?.round() != ring) {
      _ringPage.jumpToPage(ring);
    }
    _restartProgress();
  }

  void _next() {
    if (_itemIndex + 1 < _ring.items.length) {
      _goTo(_ringIndex, _itemIndex + 1);
      return;
    }
    _goTo(_ringIndex + 1, 0);
  }

  void _prev() {
    if (_itemIndex > 0) {
      _goTo(_ringIndex, _itemIndex - 1);
      return;
    }
    if (_ringIndex == 0) {
      _restartProgress();
      return;
    }
    final prev = widget.rings[_ringIndex - 1];
    _goTo(_ringIndex - 1, prev.items.length - 1);
  }

  void _hold(bool down) {
    if (down) {
      _progress.stop();
    } else {
      _progress.forward();
    }
  }

  Future<void> _like() async {
    HapticFeedback.lightImpact();
    final before = _item;
    setState(() {
      _heartBurst = true;
      widget.rings[_ringIndex].items[_itemIndex] = before.copyWith(
        liked: !before.liked,
        likeCount: (before.likeCount + (before.liked ? -1 : 1)).clamp(0, 1 << 30),
      );
    });
    Future<void>.delayed(Duration(milliseconds: 700), () {
      if (mounted) setState(() => _heartBurst = false);
    });
    try {
      final reconciled = await widget.onToggleLike(before);
      if (!mounted) return;
      setState(() {
        widget.rings[_ringIndex].items[_itemIndex] = reconciled;
      });
      if (_isMine) _prefetchInsights();
    } catch (_) {}
  }

  Future<void> _sendComment() async {
    final text = _comment.text.trim();
    if (text.isEmpty || _sendingComment) return;
    _sendingComment = true;
    _comment.clear();
    _commentFocus.unfocus();
    try {
      await widget.repo.addComment(_item.id, text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Comment sent')),
      );
    } catch (e) {
      if (!mounted) return;
      _comment.text = text;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(moderationBlockedMessage(e))),
      );
    } finally {
      _sendingComment = false;
    }
  }

  void _openProfile(StoryRing ring) {
    widget.onOpenProfile?.call(ring);
  }

  Future<void> _bootstrap() async {
    try {
      final id = await widget.repo.myAuthId();
      if (!mounted) return;
      setState(() => _myId = id);
    } catch (_) {}
    _recordView();
    _prefetchInsights();
  }

  void _recordView() {
    if (_myId == null || _isMine) return;
    final id = _item.id;
    if (id.isEmpty || !_recordedViews.add(id)) return;
    widget.repo.recordStoryView(id);
  }

  Future<void> _prefetchInsights() async {
    if (_myId == null || !_isMine) return;
    try {
      final data = await widget.repo.fetchStoryInsights(authorId: _ring.authorId);
      if (!mounted) return;
      setState(() => _insights = data);
    } catch (_) {}
  }

  Future<void> _openInsights(StoryInsightTab tab) async {
    if (_insightsOpen) return;
    _insightsOpen = true;
    _progress.stop();
    _commentFocus.unfocus();
    await showStoryInsightsSheet(
      context,
      repo: widget.repo,
      authorId: _ring.authorId,
      initial: tab,
      initialData: _insights,
    );
    _insightsOpen = false;
    if (mounted && !_commentFocus.hasFocus) _progress.forward();
    _prefetchInsights();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: PageView.builder(
          controller: _ringPage,
          itemCount: widget.rings.length,
          onPageChanged: (i) => _goTo(i, 0),
          itemBuilder: (_, ringI) {
            final ring = widget.rings[ringI];
            final item = ringI == _ringIndex
                ? _item
                : ring.items.first;
            return GestureDetector(
              onLongPressStart: (_) => _hold(true),
              onLongPressEnd: (_) => _hold(false),
              onDoubleTap: () {
                _tapTimer?.cancel();
                _like();
              },
              onTapUp: (d) {
                final w = MediaQuery.sizeOf(context).width;
                final goPrev = d.localPosition.dx < w * 0.32;
                _tapTimer?.cancel();
                _tapTimer = Timer(Duration(milliseconds: 220), () {
                  if (!mounted) return;
                  if (goPrev) {
                    _prev();
                  } else {
                    _next();
                  }
                });
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: widget.repo.postImageUrl(item.imageFileId, preview: false),
                    fit: BoxFit.cover,
                    placeholder: (_, _) => AmoraLivShimmer(
                      child: Container(color: Color(0xFF1C1A2A)),
                    ),
                    errorWidget: (_, _, _) =>
                        Container(color: AppColors.brandNight),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.center,
                        colors: [Color(0x99000000), Colors.transparent],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    top: 8,
                    child: Row(
                      children: List.generate(ring.items.length, (i) {
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 2),
                            child: AnimatedBuilder(
                              animation: _progress,
                              builder: (_, _) {
                                double v = 0;
                                if (ringI != _ringIndex) {
                                  v = 0;
                                } else if (i < _itemIndex) {
                                  v = 1;
                                } else if (i == _itemIndex) {
                                  v = _progress.value;
                                }
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: v,
                                    minHeight: 2.5,
                                    backgroundColor: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.28),
                                    color: Colors.white,
                                  ),
                                );
                              },
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 8,
                    top: 22,
                    child: Row(
                      children: [
                        TapBounce(
                          onTap: () => _openProfile(ring),
                          child: _avatar(ring),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: TapBounce(
                            onTap: () => _openProfile(ring),
                            child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ring.authorName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              Text(
                                item.createdAt.isEmpty
                                    ? 'Story'
                                    : timeago.format(
                                        DateTime.tryParse(item.createdAt) ??
                                            DateTime.now(),
                                      ),
                                style: TextStyle(
                                  fontFamily: 'Roboto',
                                  color: Colors.white.withValues(alpha: 0.72),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                          ),
                        ),
                        TapBounce(
                          onTap: () => Navigator.pop(context),
                          child: Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(Iconsax.close_circle,
                                color: Colors.white, size: 22),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (item.caption.isNotEmpty)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 88 +
                          MediaQuery.viewInsetsOf(context).bottom +
                          MediaQuery.paddingOf(context).bottom,
                      child: Text(
                        item.caption,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          color: Colors.white,
                          fontSize: 15,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  Positioned(
                    left: 12,
                    right: 72,
                    bottom: 16 +
                        MediaQuery.viewInsetsOf(context).bottom +
                        MediaQuery.paddingOf(context).bottom,
                    child: _isMine
                        ? _ownerInsightsBar()
                        : Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _comment,
                                  focusNode: _commentFocus,
                                  style: TextStyle(color: Colors.white),
                                  onSubmitted: (_) => _sendComment(),
                                  decoration: InputDecoration(
                                    hintText: 'Send a comment…',
                                    hintStyle: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.55),
                                    ),
                                    filled: true,
                                    fillColor:
                                        Colors.black.withValues(alpha: 0.45),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(24),
                                      borderSide: BorderSide.none,
                                    ),
                                    contentPadding:
                                        EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 10),
                                  ),
                                ),
                              ),
                              SizedBox(width: 8),
                              TapBounce(
                                onTap: _sendingComment ? null : _sendComment,
                                child: CircleAvatar(
                                  backgroundColor: Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.18),
                                  child: Icon(Iconsax.send_2,
                                      color: Colors.white, size: 18),
                                ),
                              ),
                            ],
                          ),
                  ),
                  Positioned(
                    right: 16,
                    bottom: 16 +
                        MediaQuery.viewInsetsOf(context).bottom +
                        MediaQuery.paddingOf(context).bottom,
                    child: TapBounce(
                      onTap: _like,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22)),
                        ),
                        child: Icon(
                          Iconsax.heart,
                          color: item.liked
                              ? AppColors.brandPrimaryLight
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                  if (_heartBurst && ringI == _ringIndex)
                    Center(
                      child: Icon(
                        Iconsax.heart,
                        size: 92,
                        color: AppColors.brandPrimaryLight,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _ownerInsightsBar() {
    final views = _insights?.viewCount ?? 0;
    final likes = _insights?.likeCount ?? 0;
    final comments = _insights?.commentCount ?? 0;
    return Row(
      children: [
        Expanded(
          child: _insightChip(
            icon: Iconsax.eye,
            label: views == 1 ? '1 view' : '$views views',
            onTap: () => _openInsights(StoryInsightTab.views),
          ),
        ),
        SizedBox(width: 6),
        Expanded(
          child: _insightChip(
            icon: Iconsax.heart,
            label: likes == 1 ? '1 like' : '$likes likes',
            onTap: () => _openInsights(StoryInsightTab.likes),
          ),
        ),
        SizedBox(width: 6),
        Expanded(
          child: _insightChip(
            iconWidget: const LiveCommentIcon(size: 14, color: Colors.white),
            label: comments == 1 ? '1 comment' : '$comments',
            onTap: () => _openInsights(StoryInsightTab.comments),
          ),
        ),
      ],
    );
  }

  Widget _insightChip({
    IconData? icon,
    Widget? iconWidget,
    required String label,
    required VoidCallback onTap,
  }) {
    return TapBounce(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: context.amoraliv.ink.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            iconWidget ?? Icon(icon!, size: 14, color: Colors.white),
            SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _avatar(StoryRing ring) {
    final url = ring.authorAvatarFileId.isEmpty
        ? null
        : widget.repo.avatarUrl(ring.authorAvatarFileId);
    final initial = ring.authorName.trim().isEmpty
        ? '?'
        : ring.authorName.trim().characters.first.toUpperCase();
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.4),
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null
          ? ColoredBox(
              color: AppColors.brandNight,
              child: Center(
                child: Text(
                  initial,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            )
          : CachedNetworkImage(imageUrl: url, fit: BoxFit.cover),
    );
  }
}
