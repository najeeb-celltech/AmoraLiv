import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_theme.dart';
import '../../social/data/social_repository.dart';

/// Post / Moment viewer screen with consistent app header, centered media,
/// and a bottom tab container holding user info, follow button, caption, and actions.
class ProfilePostViewerScreen extends StatefulWidget {
  final FeedPost post;
  final String authorName;
  final String authorAvatar;
  final Future<FeedPost> Function(FeedPost) onToggleLike;

  const ProfilePostViewerScreen({
    super.key,
    required this.post,
    required this.authorName,
    required this.authorAvatar,
    required this.onToggleLike,
  });

  @override
  State<ProfilePostViewerScreen> createState() =>
      _ProfilePostViewerScreenState();
}

class _ProfilePostViewerScreenState extends State<ProfilePostViewerScreen> {
  late FeedPost _currentPost;
  late bool _isLiked;
  late int _likeCount;
  bool _isFollowing = false;

  @override
  void initState() {
    super.initState();
    _currentPost = widget.post;
    _isLiked = widget.post.liked;
    _likeCount = widget.post.likeCount;
  }

  Future<void> _handleLikeToggle() async {
    final nextLiked = !_isLiked;
    final nextCount =
        nextLiked ? _likeCount + 1 : (_likeCount - 1).clamp(0, 1 << 30);
    setState(() {
      _isLiked = nextLiked;
      _likeCount = nextCount;
      _currentPost = _currentPost.copyWith(
        liked: nextLiked,
        likeCount: nextCount,
      );
    });

    try {
      final updated = await widget.onToggleLike(_currentPost);
      if (mounted) {
        setState(() {
          _currentPost = updated;
          _isLiked = updated.liked;
          _likeCount = updated.likeCount;
        });
      }
    } catch (_) {}
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return '$count';
  }

  Widget _buildMedia(String imagePath) {
    if (imagePath.startsWith('assets/')) {
      return Image.asset(
        imagePath,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Container(
          color: Colors.black,
          child: const Center(
            child: Icon(LucideIcons.image, color: Colors.white24, size: 48),
          ),
        ),
      );
    }
    if (imagePath.startsWith('/') ||
        imagePath.contains(r':\') ||
        File(imagePath).existsSync()) {
      return Image.file(
        File(imagePath),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Container(color: Colors.black),
      );
    }
    return CachedNetworkImage(
      imageUrl: imagePath,
      fit: BoxFit.contain,
      placeholder: (_, _) => Container(
        color: Colors.black,
        child: const Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white54),
          ),
        ),
      ),
      errorWidget: (_, _, _) => Container(
        color: Colors.black,
        child: const Center(
          child: Icon(LucideIcons.image, color: Colors.white24, size: 48),
        ),
      ),
    );
  }

  Widget _buildAuthorAvatar(String avatarPath, Color ink) {
    if (avatarPath.isNotEmpty) {
      if (avatarPath.startsWith('assets/')) {
        return CircleAvatar(
          radius: 20,
          backgroundImage: AssetImage(avatarPath),
        );
      }
      if (avatarPath.startsWith('http://') || avatarPath.startsWith('https://')) {
        return CircleAvatar(
          radius: 20,
          backgroundImage: CachedNetworkImageProvider(avatarPath),
        );
      }
      if (File(avatarPath).existsSync()) {
        return CircleAvatar(
          radius: 20,
          backgroundImage: FileImage(File(avatarPath)),
        );
      }
    }
    return CircleAvatar(
      radius: 20,
      backgroundColor: ink.withValues(alpha: 0.12),
      child: Icon(LucideIcons.user, color: ink, size: 20),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isVideo = _currentPost.kind == 'video';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ─── Header with back nav icon ─────────────────────────────────
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                border: Border(
                  bottom: BorderSide(
                    color: isDark
                        ? const Color(0xFF2E2E33)
                        : const Color(0xFFE8E8EE),
                    width: 1,
                  ),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: vox.ink,
                      size: 20,
                    ),
                    onPressed: () => Navigator.of(context).pop(_currentPost),
                  ),
                  Text(
                    isVideo ? 'Video' : 'Post',
                    style: TextStyle(
                      color: vox.ink,
                      fontSize: 17.5,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Outfit',
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(LucideIcons.share2, color: vox.ink, size: 20),
                    onPressed: () {},
                  ),
                  IconButton(
                    icon: Icon(Icons.more_vert, color: vox.ink, size: 22),
                    onPressed: () {},
                  ),
                ],
              ),
            ),

            // ─── Centered Media Area ──────────────────────────────────────
            Expanded(
              child: Container(
                width: double.infinity,
                color: Colors.black,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: _buildMedia(_currentPost.imageFileId),
                    ),
                    if (isVideo)
                      Center(
                        child: Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.black.withValues(alpha: 0.5),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.85),
                              width: 2,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 34,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // ─── Bottom Tab with User Info, Follow Button, Caption & Actions
            Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E1E24) : Colors.white,
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? const Color(0xFF2E2E33)
                        : const Color(0xFFE8E8EE),
                    width: 1,
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, -3),
                  ),
                ],
              ),
              padding: EdgeInsets.fromLTRB(
                16,
                14,
                16,
                MediaQuery.paddingOf(context).bottom + 12,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User info row: Avatar + Name + Follow button
                  Row(
                    children: [
                      _buildAuthorAvatar(widget.authorAvatar, vox.ink),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.authorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: vox.ink,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Outfit',
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => setState(() => _isFollowing = !_isFollowing),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            gradient: _isFollowing
                                ? null
                                : const LinearGradient(
                                    colors: [
                                      Color(0xFFFA22CC),
                                      Color(0xFF936CE0),
                                      Color(0xFF34ACEA),
                                    ],
                                  ),
                            color: _isFollowing
                                ? (isDark
                                    ? const Color(0xFF333338)
                                    : const Color(0xFFE8E8EE))
                                : null,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _isFollowing ? 'Following' : 'Follow',
                            style: TextStyle(
                              color: _isFollowing ? vox.ink : Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'Outfit',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Caption
                  if (_currentPost.caption.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      _currentPost.caption,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: vox.ink.withValues(alpha: 0.9),
                        fontSize: 14.5,
                        height: 1.35,
                        fontWeight: FontWeight.w400,
                        fontFamily: 'Outfit',
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),

                  // Actions row: Likes, Comments, Gift, Share
                  Row(
                    children: [
                      // Like button
                      InkWell(
                        onTap: _handleLikeToggle,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _isLiked
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: _isLiked
                                    ? const Color(0xFFFA22CC)
                                    : vox.ink,
                                size: 21,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _formatCount(_likeCount),
                                style: TextStyle(
                                  color: vox.ink,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Outfit',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),

                      // Comments button
                      InkWell(
                        onTap: () {},
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.messageCircle,
                                color: vox.ink,
                                size: 20,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _formatCount(_currentPost.commentCount),
                                style: TextStyle(
                                  color: vox.ink,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'Outfit',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const Spacer(),

                      // Gift button
                      IconButton(
                        icon: Icon(LucideIcons.gift, color: vox.ink, size: 20),
                        onPressed: () {},
                      ),

                      // Share button
                      IconButton(
                        icon: Icon(LucideIcons.share2, color: vox.ink, size: 20),
                        onPressed: () {},
                      ),
                    ],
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
