import 'social_repository.dart';

/// Realistic mock social feed data for UI design and offline / dev mode testing.
class MockSocialFeed {
  static List<StoryRing> getMockStories() {
    final now = DateTime.now().toUtc();
    final tomorrow = now.add(const Duration(hours: 24)).toIso8601String();

    return [
      StoryRing(
        authorId: 'dev_user_001',
        authorName: 'Your Story',
        authorAvatarFileId:
            'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=200&auto=format&fit=crop&q=80',
        items: [
          FeedPost(
            id: 'mock_story_dev_1',
            authorId: 'dev_user_001',
            authorName: 'Your Story',
            authorAvatarFileId:
                'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=200&auto=format&fit=crop&q=80',
            imageFileId:
                'https://images.unsplash.com/photo-1506744038136-46273834b3fb?w=1080&auto=format&fit=crop&q=80',
            caption: 'Morning serenity 🌄',
            likeCount: 42,
            commentCount: 5,
            liked: false,
            createdAt: now.subtract(const Duration(hours: 2)).toIso8601String(),
            kind: 'story',
            expiresAt: tomorrow,
          ),
        ],
      ),
      StoryRing(
        authorId: 'user_aarohi',
        authorName: 'Aarohi Roy',
        authorAvatarFileId:
            'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200&auto=format&fit=crop&q=80',
        items: [
          FeedPost(
            id: 'mock_story_aarohi_1',
            authorId: 'user_aarohi',
            authorName: 'Aarohi Roy',
            authorAvatarFileId:
                'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200&auto=format&fit=crop&q=80',
            imageFileId:
                'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=1080&auto=format&fit=crop&q=80',
            caption: 'Sun-kissed mornings ✨',
            likeCount: 184,
            commentCount: 14,
            liked: true,
            createdAt: now.subtract(const Duration(hours: 3)).toIso8601String(),
            kind: 'story',
            expiresAt: tomorrow,
          ),
        ],
      ),
      StoryRing(
        authorId: 'user_ananya',
        authorName: 'Ananya V.',
        authorAvatarFileId:
            'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=200&auto=format&fit=crop&q=80',
        items: [
          FeedPost(
            id: 'mock_story_ananya_1',
            authorId: 'user_ananya',
            authorName: 'Ananya V.',
            authorAvatarFileId:
                'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=200&auto=format&fit=crop&q=80',
            imageFileId:
                'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=1080&auto=format&fit=crop&q=80',
            caption: 'Vitamin Sea 🌊🌴',
            likeCount: 231,
            commentCount: 22,
            liked: false,
            createdAt: now.subtract(const Duration(hours: 4)).toIso8601String(),
            kind: 'story',
            expiresAt: tomorrow,
          ),
        ],
      ),
      StoryRing(
        authorId: 'user_kabir',
        authorName: 'Kabir Mehta',
        authorAvatarFileId:
            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&auto=format&fit=crop&q=80',
        items: [
          FeedPost(
            id: 'mock_story_kabir_1',
            authorId: 'user_kabir',
            authorName: 'Kabir Mehta',
            authorAvatarFileId:
                'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&auto=format&fit=crop&q=80',
            imageFileId:
                'https://images.unsplash.com/photo-1469474968028-56623f02e42e?w=1080&auto=format&fit=crop&q=80',
            caption: 'Weekend hike complete ⛰️',
            likeCount: 95,
            commentCount: 9,
            liked: false,
            createdAt: now.subtract(const Duration(hours: 5)).toIso8601String(),
            kind: 'story',
            expiresAt: tomorrow,
          ),
        ],
      ),
      StoryRing(
        authorId: 'user_tara',
        authorName: 'Tara Sharma',
        authorAvatarFileId:
            'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=200&auto=format&fit=crop&q=80',
        items: [
          FeedPost(
            id: 'mock_story_tara_1',
            authorId: 'user_tara',
            authorName: 'Tara Sharma',
            authorAvatarFileId:
                'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=200&auto=format&fit=crop&q=80',
            imageFileId:
                'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=1080&auto=format&fit=crop&q=80',
            caption: 'Latte art perfected ☕🤍',
            likeCount: 156,
            commentCount: 18,
            liked: true,
            createdAt: now.subtract(const Duration(hours: 6)).toIso8601String(),
            kind: 'story',
            expiresAt: tomorrow,
          ),
        ],
      ),
      StoryRing(
        authorId: 'user_rohan',
        authorName: 'Rohan Joshi',
        authorAvatarFileId:
            'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?w=200&auto=format&fit=crop&q=80',
        items: [
          FeedPost(
            id: 'mock_story_rohan_1',
            authorId: 'user_rohan',
            authorName: 'Rohan Joshi',
            authorAvatarFileId:
                'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?w=200&auto=format&fit=crop&q=80',
            imageFileId:
                'https://images.unsplash.com/photo-1519741497674-611481863552?w=1080&auto=format&fit=crop&q=80',
            caption: 'Acoustic night sessions 🎸',
            likeCount: 88,
            commentCount: 7,
            liked: false,
            createdAt: now.subtract(const Duration(hours: 7)).toIso8601String(),
            kind: 'story',
            expiresAt: tomorrow,
          ),
        ],
      ),
    ];
  }

  static List<FeedPost> getMockPosts() {
    final now = DateTime.now().toUtc();

    return [
      FeedPost(
        id: 'mock_post_1',
        authorId: 'user_aarohi',
        authorName: 'Aarohi Roy',
        authorAvatarFileId:
            'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200&auto=format&fit=crop&q=80',
        imageFileId:
            'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=1080&auto=format&fit=crop&q=80',
        caption: 'Golden hours & quiet corners ✨ What is your favorite weekend ritual?',
        likeCount: 384,
        commentCount: 29,
        liked: true,
        createdAt: now.subtract(const Duration(hours: 1)).toIso8601String(),
        kind: 'post',
      ),
      FeedPost(
        id: 'mock_post_2',
        authorId: 'user_ananya',
        authorName: 'Ananya Verma',
        authorAvatarFileId:
            'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=200&auto=format&fit=crop&q=80',
        imageFileId:
            'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=1080&auto=format&fit=crop&q=80',
        caption: 'Salt in the air, sand in my hair. Take me back to this sunset 🌅🌊',
        likeCount: 512,
        commentCount: 47,
        liked: false,
        createdAt: now.subtract(const Duration(hours: 3)).toIso8601String(),
        kind: 'post',
      ),
      FeedPost(
        id: 'mock_post_3',
        authorId: 'user_kabir',
        authorName: 'Kabir Mehta',
        authorAvatarFileId:
            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&auto=format&fit=crop&q=80',
        imageFileId:
            'https://images.unsplash.com/photo-1469474968028-56623f02e42e?w=1080&auto=format&fit=crop&q=80',
        caption: 'Escaped the city noise for this view. Nature always recharges the soul 🌲🍃',
        likeCount: 198,
        commentCount: 16,
        liked: false,
        createdAt: now.subtract(const Duration(hours: 6)).toIso8601String(),
        kind: 'post',
      ),
      FeedPost(
        id: 'mock_post_4',
        authorId: 'user_tara',
        authorName: 'Tara Sharma',
        authorAvatarFileId:
            'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=200&auto=format&fit=crop&q=80',
        imageFileId:
            'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=1080&auto=format&fit=crop&q=80',
        caption: 'New work corner setup and fresh coffee. Ready to build something exciting today 💻☕',
        likeCount: 276,
        commentCount: 21,
        liked: true,
        createdAt: now.subtract(const Duration(hours: 8)).toIso8601String(),
        kind: 'post',
      ),
      FeedPost(
        id: 'mock_post_5',
        authorId: 'user_pooja',
        authorName: 'Pooja Kapoor',
        authorAvatarFileId:
            'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200&auto=format&fit=crop&q=80',
        imageFileId:
            'https://images.unsplash.com/photo-1515886657613-9f3515b0c78f?w=1080&auto=format&fit=crop&q=80',
        caption: 'Dressed up with nowhere to go... except taking good pictures 🖤✨',
        likeCount: 449,
        commentCount: 38,
        liked: false,
        createdAt: now.subtract(const Duration(hours: 12)).toIso8601String(),
        kind: 'post',
      ),
      FeedPost(
        id: 'mock_post_6',
        authorId: 'user_rohan',
        authorName: 'Rohan Joshi',
        authorAvatarFileId:
            'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?w=200&auto=format&fit=crop&q=80',
        imageFileId:
            'https://images.unsplash.com/photo-1519741497674-611481863552?w=1080&auto=format&fit=crop&q=80',
        caption: 'Nights under warm lights and timeless music. Moments to keep forever 🎵🥂',
        likeCount: 165,
        commentCount: 12,
        liked: false,
        createdAt: now.subtract(const Duration(days: 1)).toIso8601String(),
        kind: 'post',
      ),
    ];
  }

  static FeedSnapshot getHomeSnapshot(String scope) {
    return FeedSnapshot(
      scope: scope,
      posts: getMockPosts(),
      stories: getMockStories(),
      nextCursor: null,
      fetchedAt: DateTime.now(),
    );
  }

  static List<PostComment> getMockComments(String postId) {
    final now = DateTime.now();
    return [
      PostComment(
        id: 'mock_comment_1',
        postId: postId,
        userId: 'user_ananya',
        authorName: 'Ananya Verma',
        text: 'So stunning! Absolutely love the colors here ❤️',
        createdAt: now.subtract(const Duration(minutes: 35)).toIso8601String(),
      ),
      PostComment(
        id: 'mock_comment_2',
        postId: postId,
        userId: 'user_kabir',
        authorName: 'Kabir Mehta',
        text: 'Great capture! What location is this?',
        createdAt: now.subtract(const Duration(minutes: 18)).toIso8601String(),
      ),
      PostComment(
        id: 'mock_comment_3',
        postId: postId,
        userId: 'user_tara',
        authorName: 'Tara Sharma',
        text: 'Vibes are unmatched ✨✨',
        createdAt: now.subtract(const Duration(minutes: 5)).toIso8601String(),
      ),
    ];
  }
}
