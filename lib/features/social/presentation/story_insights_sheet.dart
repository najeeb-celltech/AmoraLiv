import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../data/social_repository.dart';
import 'profile_view_screen.dart';

enum StoryInsightTab { comments, views, likes }

Future<void> showStoryInsightsSheet(
  BuildContext context, {
  required SocialRepository repo,
  required String authorId,
  StoryInsightTab initial = StoryInsightTab.views,
  StoryInsights? initialData,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _StoryInsightsSheet(
      repo: repo,
      authorId: authorId,
      initial: initial,
      initialData: initialData,
    ),
  );
}

class _StoryInsightsSheet extends StatefulWidget {
  final SocialRepository repo;
  final String authorId;
  final StoryInsightTab initial;
  final StoryInsights? initialData;

  const _StoryInsightsSheet({
    required this.repo,
    required this.authorId,
    required this.initial,
    this.initialData,
  });

  @override
  State<_StoryInsightsSheet> createState() => _StoryInsightsSheetState();
}

class _StoryInsightsSheetState extends State<_StoryInsightsSheet> {
  late StoryInsightTab _tab;
  StoryInsights _data = StoryInsights.empty;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tab = widget.initial;
    if (widget.initialData != null) {
      _data = widget.initialData!;
      _loading = false;
    }
    _load();
  }

  Future<void> _load() async {
    try {
      final next = await widget.repo.fetchStoryInsights(authorId: widget.authorId);
      if (!mounted) return;
      setState(() {
        _data = next;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (widget.initialData == null) {
          _error = e.toString().replaceFirst('Exception: ', '');
        }
      });
    }
  }

  List<StoryInsightPerson> get _rows => switch (_tab) {
        StoryInsightTab.comments => _data.comments,
        StoryInsightTab.views => _data.viewers,
        StoryInsightTab.likes => _data.likers,
      };

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final height = MediaQuery.sizeOf(context).height * 0.62;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: Color(0xFF161320),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Story insights',
              style: TextStyle(
                fontFamily: 'Roboto',
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Text(
                'People who viewed or liked any of your stories',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.58),
                  fontSize: 12.5,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Row(
                children: [
                  _tabChip(
                    StoryInsightTab.comments,
                    'Comments',
                    _data.commentCount,
                    null,
                    iconWidget: const LiveCommentIcon(size: 15, color: Colors.white),
                  ),
                  SizedBox(width: 8),
                  _tabChip(
                    StoryInsightTab.views,
                    'Views',
                    _data.viewCount,
                    Iconsax.eye,
                  ),
                  SizedBox(width: 8),
                  _tabChip(
                    StoryInsightTab.likes,
                    'Likes',
                    _data.likeCount,
                    Iconsax.heart,
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: Colors.white.withValues(alpha: 0.08)),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _tabChip(
    StoryInsightTab tab,
    String label,
    int count,
    IconData? icon, {
    Widget? iconWidget,
  }) {
    final on = _tab == tab;
    return Expanded(
      child: TapBounce(
        onTap: () => setState(() => _tab = tab),
        child: AnimatedContainer(
          duration: Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: on
                ? LinearGradient(
                    colors: [
                      AppColors.brandPrimary,
                      AppColors.brandSecondary,
                      AppColors.brandAccent,
                    ],
                  )
                : null,
            color: on ? null : Colors.white.withValues(alpha: 0.06),
          ),
          child: Column(
            children: [
              iconWidget ?? Icon(icon!, size: 15, color: Colors.white),
              SizedBox(height: 3),
              Text(
                '$count',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: on ? 0.95 : 0.62),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_loading && widget.initialData == null) {
      return AmoraLivListShimmer(rows: 6);
    }
    if (_error != null && _rows.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
          ),
        ),
      );
    }
    if (_rows.isEmpty) {
      final empty = switch (_tab) {
        StoryInsightTab.comments => 'No comments on your stories yet.',
        StoryInsightTab.views => 'No views on your stories yet.',
        StoryInsightTab.likes => 'No likes on your stories yet.',
      };
      return Center(
        child: Text(
          empty,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.55)),
        ),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(14, 10, 14, 24),
      itemCount: _rows.length,
      itemBuilder: (_, i) => _personTile(_rows[i]),
    );
  }

  Widget _personTile(StoryInsightPerson p) {
    final when = _tab == StoryInsightTab.likes
        ? p.likedAt
        : (_tab == StoryInsightTab.views ? p.viewedAt : p.createdAt);
    final time = when == null || when.isEmpty
        ? ''
        : timeago.format(DateTime.tryParse(when) ?? DateTime.now());
    final url = p.avatarFileId.isEmpty
        ? null
        : widget.repo.avatarUrl(p.avatarFileId);
    final initial = p.displayName.trim().isEmpty
        ? '?'
        : p.displayName.trim().characters.first.toUpperCase();

    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: TapBounce(
        onTap: p.userId.isEmpty
            ? null
            : () {
                Navigator.pop(context);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProfileViewScreen(
                      authId: p.userId,
                      displayName: p.displayName,
                    ),
                  ),
                );
              },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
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
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  if (_tab == StoryInsightTab.comments &&
                      (p.text ?? '').isNotEmpty)
                    Text(
                      p.text!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 13,
                        height: 1.3,
                      ),
                    )
                  else if (time.isNotEmpty)
                    Text(
                      time,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            if (_tab == StoryInsightTab.likes)
              Icon(Iconsax.heart, size: 16, color: AppColors.brandPrimaryLight),
            if (_tab == StoryInsightTab.views)
              Icon(Iconsax.eye, size: 16, color: Colors.white.withValues(alpha: 0.45)),
          ],
        ),
      ),
    );
  }
}
