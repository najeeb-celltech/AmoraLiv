import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../social/data/social_repository.dart';

/// Post / Moment viewer screen displaying media with back navigation header,
/// actions (share, like, comment, gift, three dots) placed directly on the post,
/// and bottom user info with follow button placed right after the user name.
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
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          color: const Color(0xFF0F0E17),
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
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(color: const Color(0xFF0F0E17)),
      );
    }
    return CachedNetworkImage(
      imageUrl: imagePath,
      fit: BoxFit.cover,
      placeholder: (_, _) => Container(
        color: const Color(0xFF0F0E17),
        child: const Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white54),
          ),
        ),
      ),
      errorWidget: (_, _, _) => Container(
        color: const Color(0xFF0F0E17),
        child: const Center(
          child: Icon(LucideIcons.image, color: Colors.white24, size: 48),
        ),
      ),
    );
  }

  Widget _buildAuthorAvatar(String avatarPath) {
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
      try {
        if (File(avatarPath).existsSync()) {
          return CircleAvatar(
            radius: 20,
            backgroundImage: FileImage(File(avatarPath)),
          );
        }
      } catch (_) {}
    }
    return CircleAvatar(
      radius: 20,
      backgroundColor: Colors.white.withValues(alpha: 0.25),
      child: const Icon(LucideIcons.user, color: Colors.white, size: 20),
    );
  }

  Widget _buildOverlayAction({
    required IconData icon,
    required String label,
    Color iconColor = Colors.white,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: iconColor,
            size: 28,
            shadows: const [
              Shadow(blurRadius: 6, color: Colors.black54),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFamily: 'Outfit',
              shadows: [
                Shadow(blurRadius: 4, color: Colors.black54),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final isVideo = _currentPost.kind == 'video';

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Post Media (Photo / Video Thumbnail)
          Positioned.fill(
            child: _buildMedia(_currentPost.imageFileId),
          ),

          // 2. Video Play Icon in center if video
          if (isVideo)
            Center(
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.45),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.85),
                    width: 2,
                  ),
                ),
                child: const Center(
                  child: Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 36,
                  ),
                ),
              ),
            ),

          // 3. Top Vignette Gradient for clean header contrast
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 120,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.65),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // 4. Bottom Vignette Gradient for clean bottom caption & action readability
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 280,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.88),
                    Colors.black.withValues(alpha: 0.45),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),

          // 5. Header with Back Nav Icon Only (No text at top)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      onPressed: () => Navigator.of(context).pop(_currentPost),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 6. Action Icons Placed In The Post Itself (Right side overlay above bottom user info)
          Positioned(
            right: 14,
            bottom: bottomPadding + 115,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Share button icon
                _buildOverlayAction(
                  icon: LucideIcons.share2,
                  label: 'Share',
                  onTap: () {},
                ),
                const SizedBox(height: 20),

                // Like button icon
                _buildOverlayAction(
                  icon: _isLiked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  iconColor:
                      _isLiked ? const Color(0xFFFA22CC) : Colors.white,
                  label: _formatCount(_likeCount),
                  onTap: _handleLikeToggle,
                ),
                const SizedBox(height: 20),

                // Comments button icon
                _buildOverlayAction(
                  icon: LucideIcons.messageSquare,
                  label: _formatCount(_currentPost.commentCount),
                  onTap: () {},
                ),
                const SizedBox(height: 20),

                // Gift button icon
                _buildOverlayAction(
                  icon: LucideIcons.gift,
                  label: 'Gift',
                  onTap: () {},
                ),
                const SizedBox(height: 20),

                // Three dots (...)
                GestureDetector(
                  onTap: () {},
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: const Icon(
                      Icons.more_horiz,
                      color: Colors.white,
                      size: 28,
                      shadows: [
                        Shadow(blurRadius: 4, color: Colors.black54),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 7. Bottom Area: User Avatar, Name, Follow Button right after name, and Caption
          Positioned(
            left: 16,
            right: 16,
            bottom: bottomPadding + 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // User info row: Avatar + User Name + Follow button right after the name
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _buildAuthorAvatar(
                      widget.authorAvatar.isNotEmpty
                          ? widget.authorAvatar
                          : _currentPost.authorAvatarFileId,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        widget.authorName.isNotEmpty
                            ? widget.authorName
                            : (_currentPost.authorName.isNotEmpty
                                ? _currentPost.authorName
                                : 'AmoraLiv User'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Outfit',
                          letterSpacing: -0.2,
                          shadows: [
                            Shadow(blurRadius: 4, color: Colors.black54),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Follow button placed right after the name
                    GestureDetector(
                      onTap: () => setState(() => _isFollowing = !_isFollowing),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: _isFollowing
                              ? Colors.white.withValues(alpha: 0.25)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 5,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          _isFollowing ? 'Following' : 'Follow',
                          style: TextStyle(
                            color: _isFollowing ? Colors.white : Colors.black,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Outfit',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                if (_currentPost.caption.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  // Caption
                  Text(
                    _currentPost.caption,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      height: 1.35,
                      fontWeight: FontWeight.w400,
                      fontFamily: 'Outfit',
                      shadows: [
                        Shadow(blurRadius: 4, color: Colors.black54),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
