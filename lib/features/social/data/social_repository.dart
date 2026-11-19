import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';
import '../../auth/data/auth_repository.dart';
import 'image_compress.dart';
import 'mock_social_feed.dart';

class FeedPost {
  final String id;
  final String authorId;
  final String authorName;
  final String authorAvatarFileId;
  final String imageFileId;
  final String caption;
  final int likeCount;
  final int commentCount;
  final bool liked;
  final String createdAt;
  final String kind;
  final String expiresAt;

  FeedPost({
    required this.id,
    required this.authorId,
    this.authorName = 'AmoraLiv user',
    this.authorAvatarFileId = '',
    required this.imageFileId,
    required this.caption,
    required this.likeCount,
    this.commentCount = 0,
    required this.liked,
    required this.createdAt,
    this.kind = 'post',
    this.expiresAt = '',
  });

  bool get isStory => kind == 'story';

  bool get storyExpired {
    if (!isStory) return false;
    if (expiresAt.isEmpty) return true;
    final t = DateTime.tryParse(expiresAt);
    return t == null || !t.toUtc().isAfter(DateTime.now().toUtc());
  }

  int get diamondCount {
    final hash = id.hashCode.abs();
    return (likeCount * 120 + (hash % 6000) + 4200);
  }

  FeedPost copyWith({int? likeCount, int? commentCount, bool? liked}) =>
      FeedPost(
        id: id,
        authorId: authorId,
        authorName: authorName,
        authorAvatarFileId: authorAvatarFileId,
        imageFileId: imageFileId,
        caption: caption,
        likeCount: (likeCount ?? this.likeCount).clamp(0, 1 << 30),
        commentCount: (commentCount ?? this.commentCount).clamp(0, 1 << 30),
        liked: liked ?? this.liked,
        createdAt: createdAt,
        kind: kind,
        expiresAt: expiresAt,
      );

  factory FeedPost.fromJson(Map<String, dynamic> j) => FeedPost(
        id: j['id'] as String,
        authorId: j['authorId'] as String,
        authorName: (j['authorName'] as String?)?.trim().isNotEmpty == true
            ? (j['authorName'] as String).trim()
            : 'AmoraLiv user',
        authorAvatarFileId: (j['authorAvatarFileId'] as String?) ?? '',
        imageFileId: j['imageFileId'] as String,
        caption: (j['caption'] as String?) ?? '',
        likeCount: ((j['likeCount'] as num?)?.toInt() ?? 0).clamp(0, 1 << 30),
        commentCount:
            ((j['commentCount'] as num?)?.toInt() ?? 0).clamp(0, 1 << 30),
        liked: (j['liked'] as bool?) ?? false,
        createdAt: (j['createdAt'] as String?) ?? '',
        kind: (j['kind'] as String?) == 'story' ? 'story' : 'post',
        expiresAt: (j['expiresAt'] as String?) ?? '',
      );
}

class StoryRing {
  final String authorId;
  final String authorName;
  final String authorAvatarFileId;
  final List<FeedPost> items;

  StoryRing({
    required this.authorId,
    required this.authorName,
    required this.authorAvatarFileId,
    required this.items,
  });

  factory StoryRing.fromJson(Map<String, dynamic> j) => StoryRing(
        authorId: j['authorId'] as String,
        authorName: (j['authorName'] as String?)?.trim().isNotEmpty == true
            ? (j['authorName'] as String).trim()
            : 'AmoraLiv user',
        authorAvatarFileId: (j['authorAvatarFileId'] as String?) ?? '',
        items: ((j['items'] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .map(FeedPost.fromJson)
            .toList(),
      );
}

class PostComment {
  final String id;
  final String postId;
  final String userId;
  final String authorName;
  final String text;
  final String createdAt;
  final bool pendingModeration;

  PostComment({
    required this.id,
    required this.postId,
    required this.userId,
    required this.authorName,
    required this.text,
    required this.createdAt,
    this.pendingModeration = false,
  });

  bool get isSafetyNotice => text.startsWith('[AmoraLiv Safety]');

  PostComment copyWith({
    String? text,
    bool? pendingModeration,
  }) =>
      PostComment(
        id: id,
        postId: postId,
        userId: userId,
        authorName: authorName,
        text: text ?? this.text,
        createdAt: createdAt,
        pendingModeration: pendingModeration ?? this.pendingModeration,
      );
}

class FeedPage {
  final List<FeedPost> posts;
  final String? nextCursor;
  const FeedPage({required this.posts, this.nextCursor});
}

class FeedSnapshot {
  final String scope;
  final List<FeedPost> posts;
  final List<StoryRing> stories;
  final String? nextCursor;
  final DateTime fetchedAt;

  const FeedSnapshot({
    required this.scope,
    required this.posts,
    required this.stories,
    required this.nextCursor,
    required this.fetchedAt,
  });
}

class StoryInsightPerson {
  final String userId;
  final String displayName;
  final String avatarFileId;
  final String? viewedAt;
  final String? likedAt;
  final String? text;
  final String? createdAt;
  final String? postId;

  const StoryInsightPerson({
    required this.userId,
    required this.displayName,
    required this.avatarFileId,
    this.viewedAt,
    this.likedAt,
    this.text,
    this.createdAt,
    this.postId,
  });

  factory StoryInsightPerson.fromJson(Map<String, dynamic> j) =>
      StoryInsightPerson(
        userId: (j['userId'] as String?) ?? '',
        displayName: (j['displayName'] as String?)?.trim().isNotEmpty == true
            ? (j['displayName'] as String).trim()
            : ((j['authorName'] as String?)?.trim().isNotEmpty == true
                ? (j['authorName'] as String).trim()
                : 'AmoraLiv user'),
        avatarFileId: (j['avatarFileId'] as String?) ?? '',
        viewedAt: j['viewedAt'] as String?,
        likedAt: j['likedAt'] as String?,
        text: j['text'] as String?,
        createdAt: j['createdAt'] as String?,
        postId: j['postId'] as String?,
      );
}

class StoryInsights {
  final List<StoryInsightPerson> viewers;
  final List<StoryInsightPerson> likers;
  final List<StoryInsightPerson> comments;
  final int viewCount;
  final int likeCount;
  final int commentCount;

  const StoryInsights({
    required this.viewers,
    required this.likers,
    required this.comments,
    required this.viewCount,
    required this.likeCount,
    required this.commentCount,
  });

  static const empty = StoryInsights(
    viewers: [],
    likers: [],
    comments: [],
    viewCount: 0,
    likeCount: 0,
    commentCount: 0,
  );
}

class SocialRepository {
  static const _followedPrefsKey = 'amoraliv_followed_user_ids';
  static const _unfollowedPrefsKey = 'amoraliv_unfollowed_user_ids';

  SocialRepository(this._svc) {
    _hydrateFollowState();
  }
  final AppwriteService _svc;

  static const _feedTtl = Duration(seconds: 45);
  final Map<String, FeedSnapshot> _feedCache = {};
  Future<FeedSnapshot>? _homeInflight;
  String? _homeInflightScope;

  final Set<String> _localFollowed = <String>{};
  final Set<String> _localUnfollowed = <String>{};

  Future<void> _hydrateFollowState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final followedList = prefs.getStringList(_followedPrefsKey) ?? [];
      final unfollowedList = prefs.getStringList(_unfollowedPrefsKey) ?? [];
      _localFollowed.addAll(followedList);
      _localUnfollowed.addAll(unfollowedList);
    } catch (_) {}
  }

  Future<void> _persistFollowState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_followedPrefsKey, _localFollowed.toList());
      await prefs.setStringList(_unfollowedPrefsKey, _localUnfollowed.toList());
    } catch (_) {}
  }

  bool isLocallyFollowed(String followeeId) => _localFollowed.contains(followeeId);
  bool isLocallyUnfollowed(String followeeId) => _localUnfollowed.contains(followeeId);

  /// Feed grid uses a resized preview; full view is for the post viewer.
  String postImageUrl(String fileId, {bool preview = true}) {
    if (fileId.startsWith('http://') || fileId.startsWith('https://')) {
      return fileId;
    }
    return preview
        ? _svc.filePreview(AppEnv.postImagesBucket, fileId, width: 720, quality: 70)
        : _svc.fileView(AppEnv.postImagesBucket, fileId);
  }

  String avatarUrl(String? fileId) {
    if (fileId != null &&
        (fileId.startsWith('http://') || fileId.startsWith('https://'))) {
      return fileId;
    }
    return _svc.filePreview(AppEnv.avatarsBucket, fileId, width: 160, quality: 70);
  }

  Future<String> _myAuthId() async {
    if (AuthRepository.isDevSession) return 'dev_user_001';
    return (await _svc.account.get()).$id;
  }

  Future<String> myAuthId() => _myAuthId();

  /// Returns the current user's role ('boy'|'girl'|'admin') for gating UI
  /// affordances like the call button. Empty string on failure.
  Future<String> myRole() async {
    if (AuthRepository.isDevSession) return 'boy';
    try {
      final me = await _myAuthId();
      final res = await _svc.databases.listDocuments(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.usersCollection,
        queries: [Query.equal('authId', me), Query.limit(1)],
      );
      if (res.documents.isEmpty) return '';
      return (res.documents.first.data['role'] as String?) ?? '';
    } catch (_) {
      return '';
    }
  }

  Map<String, dynamic> _decodeFn(String raw) {
    final text = raw.trim();
    if (text.isEmpty) throw Exception('empty feed response');
    final data = jsonDecode(text);
    if (data is! Map) throw Exception('invalid feed response');
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> _execFeed(Map<String, dynamic> body) async {
    Future<Map<String, dynamic>> once() async {
      final res = await _svc.functions.createExecution(
        functionId: AppEnv.fnSocialFeed,
        body: jsonEncode(body),
        xasync: false,
      );
      final data = _decodeFn(res.responseBody);
      if (data['ok'] != true) {
        throw Exception((data['error'] ?? 'feed failed').toString());
      }
      return data;
    }

    try {
      return await once();
    } catch (_) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      return once();
    }
  }

  List<FeedPost> _postsOf(Map<String, dynamic> data) =>
      ((data['posts'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => FeedPost.fromJson(Map<String, dynamic>.from(e)))
          .toList();

  List<StoryRing> _storiesOf(Map<String, dynamic> data) =>
      ((data['stories'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => StoryRing.fromJson(Map<String, dynamic>.from(e)))
          .where((r) => r.items.isNotEmpty)
          .toList();

  FeedSnapshot? peekFeed(String scope) {
    final hit = _feedCache[scope];
    if (hit == null) return null;
    if (DateTime.now().difference(hit.fetchedAt) > _feedTtl) return null;
    return hit;
  }

  void invalidateFeed([String? scope]) {
    if (scope == null) {
      _feedCache.clear();
    } else {
      _feedCache.remove(scope);
    }
  }

  Future<FeedSnapshot> prefetchHome({String scope = 'explore'}) async {
    try {
      return await fetchHome(scope: scope, limit: 8);
    } catch (_) {
      return peekFeed(scope) ?? MockSocialFeed.getHomeSnapshot(scope);
    }
  }

  Future<FeedSnapshot> fetchHome({
    String scope = 'explore',
    int limit = 8,
    bool force = false,
  }) async {
    if (AuthRepository.isDevSession) {
      final mock = MockSocialFeed.getHomeSnapshot(scope);
      _feedCache[scope] = mock;
      return mock;
    }

    if (!force) {
      final hit = peekFeed(scope);
      if (hit != null && hit.posts.isNotEmpty) return hit;
    }
    if (_homeInflight != null && _homeInflightScope == scope) {
      try {
        final pending = await _homeInflight!;
        if (!force && pending.posts.isNotEmpty) return pending;
      } catch (_) {
        final mock = MockSocialFeed.getHomeSnapshot(scope);
        _feedCache[scope] = mock;
        return mock;
      }
    }

    final future = () async {
      try {
        final data = await _execFeed({
          'scope': scope,
          'limit': limit,
          'includeStories': true,
        });
        final next = data['nextCursor'] as String?;
        var stories = _storiesOf(data);
        if (data['storiesIncluded'] != true) {
          stories = await fetchStories();
        }
        final posts = _postsOf(data);
        if (posts.isEmpty) {
          final mock = MockSocialFeed.getHomeSnapshot(scope);
          _feedCache[scope] = mock;
          return mock;
        }
        final snap = FeedSnapshot(
          scope: scope,
          posts: posts,
          stories: stories,
          nextCursor: (next != null && next.isNotEmpty) ? next : null,
          fetchedAt: DateTime.now(),
        );
        _feedCache[scope] = snap;
        return snap;
      } catch (_) {
        final mock = MockSocialFeed.getHomeSnapshot(scope);
        _feedCache[scope] = mock;
        return mock;
      }
    }();

    _homeInflight = future;
    _homeInflightScope = scope;
    try {
      return await future;
    } finally {
      if (identical(_homeInflight, future)) {
        _homeInflight = null;
        _homeInflightScope = null;
      }
    }
  }

  Future<FeedPage> fetchFeed({
    String scope = 'following',
    String? cursor,
    int limit = 8,
  }) async {
    if (AuthRepository.isDevSession) {
      return FeedPage(posts: MockSocialFeed.getMockPosts());
    }
    try {
      final data = await _execFeed({
        'scope': scope,
        'cursor': cursor,
        'limit': limit,
        'includeStories': false,
      });
      final next = data['nextCursor'] as String?;
      return FeedPage(
        posts: _postsOf(data),
        nextCursor: (next != null && next.isNotEmpty) ? next : null,
      );
    } catch (_) {
      return FeedPage(posts: MockSocialFeed.getMockPosts());
    }
  }

  Future<List<StoryRing>> fetchStories() async {
    if (AuthRepository.isDevSession) {
      return MockSocialFeed.getMockStories();
    }
    try {
      final data = await _execFeed({'scope': 'stories', 'limit': 12});
      final stories = _storiesOf(data);
      final explore = _feedCache['explore'];
      if (explore != null) {
        _feedCache['explore'] = FeedSnapshot(
          scope: explore.scope,
          posts: explore.posts,
          stories: stories,
          nextCursor: explore.nextCursor,
          fetchedAt: explore.fetchedAt,
        );
      }
      return stories;
    } catch (_) {
      final cached = peekFeed('explore')?.stories;
      if (cached != null && cached.isNotEmpty) return cached;
      return MockSocialFeed.getMockStories();
    }
  }

  /// Live (unexpired) stories for one author — used on their profile avatar.
  Future<StoryRing?> fetchAuthorStories(
    String authId, {
    String authorName = 'AmoraLiv user',
    String authorAvatarFileId = '',
  }) async {
    if (authId.isEmpty) return null;
    try {
      models.DocumentList res;
      try {
        res = await _svc.databases.listDocuments(
          databaseId: AppEnv.databaseId,
          collectionId: AppEnv.postsCollection,
          queries: [
            Query.equal('authorId', authId),
            Query.equal('kind', 'story'),
            Query.equal('isHidden', false),
            Query.orderDesc('\$createdAt'),
            Query.limit(20),
          ],
        );
      } catch (_) {
        res = await _svc.databases.listDocuments(
          databaseId: AppEnv.databaseId,
          collectionId: AppEnv.postsCollection,
          queries: [
            Query.equal('authorId', authId),
            Query.equal('isHidden', false),
            Query.orderDesc('\$createdAt'),
            Query.limit(40),
          ],
        );
      }
      final now = DateTime.now().toUtc();
      final items = res.documents.where((d) {
        if ((d.data['kind'] as String?) != 'story') return false;
        final exp = (d.data['expiresAt'] as String?) ?? '';
        if (exp.isEmpty) return false;
        final t = DateTime.tryParse(exp);
        return t != null && t.toUtc().isAfter(now);
      }).map((d) {
        final imageId = d.data['imageFileId'] as String? ?? '';
        return FeedPost(
          id: d.$id,
          authorId: authId,
          authorName: authorName,
          authorAvatarFileId: authorAvatarFileId,
          imageFileId: imageId,
          caption: (d.data['caption'] as String?) ?? '',
          likeCount:
              ((d.data['likeCount'] as num?)?.toInt() ?? 0).clamp(0, 1 << 30),
          commentCount: ((d.data['commentCount'] as num?)?.toInt() ?? 0)
              .clamp(0, 1 << 30),
          liked: false,
          createdAt: d.$createdAt,
          kind: 'story',
          expiresAt: (d.data['expiresAt'] as String?) ?? '',
        );
      }).where((p) => p.imageFileId.isNotEmpty).toList();
      if (items.isEmpty) return null;
      return StoryRing(
        authorId: authId,
        authorName: authorName,
        authorAvatarFileId: authorAvatarFileId,
        items: items,
      );
    } catch (_) {
      return null;
    }
  }

  Future<FeedPost> createPost({
    required String imagePath,
    required String caption,
    String kind = 'post',
  }) async {
    final me = await _myAuthId();
    final isStory = kind == 'story';
    // Always upload a compressed WebP (caller may already pass webp).
    final uploadPath = imagePath.endsWith('.webp')
        ? imagePath
        : await _compressIfNeeded(imagePath);
    final file = await _svc.storage.createFile(
      bucketId: AppEnv.postImagesBucket,
      fileId: ID.unique(),
      file: InputFile.fromPath(path: uploadPath),
      permissions: [
        Permission.read(Role.any()),
        Permission.update(Role.user(me)),
        Permission.delete(Role.user(me)),
      ],
    );
    final expiresAt = isStory
        ? DateTime.now().toUtc().add(const Duration(hours: 24)).toIso8601String()
        : null;
    final data = <String, dynamic>{
      'authorId': me,
      'imageFileId': file.$id,
      'caption': caption.substring(0, caption.length.clamp(0, 500)),
      'likeCount': 0,
      'commentCount': 0,
      'isHidden': false,
      'kind': isStory ? 'story' : 'post',
      'expiresAt': ?expiresAt,
    };
    models.Document doc;
    try {
      doc = await _svc.databases.createDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.postsCollection,
        documentId: ID.unique(),
        data: data,
        permissions: [
          Permission.read(Role.any()),
          Permission.update(Role.user(me)),
          Permission.delete(Role.user(me)),
        ],
      );
    } catch (_) {
      data.remove('kind');
      data.remove('expiresAt');
      doc = await _svc.databases.createDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.postsCollection,
        documentId: ID.unique(),
        data: data,
        permissions: [
          Permission.read(Role.any()),
          Permission.update(Role.user(me)),
          Permission.delete(Role.user(me)),
        ],
      );
    }
    return FeedPost(
      id: doc.$id,
      authorId: me,
      imageFileId: file.$id,
      caption: caption,
      likeCount: 0,
      liked: false,
      createdAt: doc.$createdAt,
      kind: isStory ? 'story' : 'post',
      expiresAt: expiresAt ?? '',
    );
  }

  Future<void> deletePost(FeedPost post) async {
    await _svc.databases.deleteDocument(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.postsCollection,
      documentId: post.id,
    );
    try {
      await _svc.storage.deleteFile(bucketId: AppEnv.postImagesBucket, fileId: post.imageFileId);
    } catch (_) {}
  }

  Future<List<PostComment>> fetchComments(String postId, {int limit = 50}) async {
    if (AuthRepository.isDevSession) {
      return MockSocialFeed.getMockComments(postId);
    }
    try {
      final res = await _svc.databases.listDocuments(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.postCommentsCollection,
        queries: [
          Query.equal('postId', postId),
          Query.orderDesc('\$createdAt'),
          Query.limit(limit),
        ],
      );
      return res.documents
          .map((d) => PostComment(
                id: d.$id,
                postId: d.data['postId'] as String? ?? postId,
                userId: d.data['userId'] as String? ?? '',
                authorName: (d.data['authorName'] as String?)?.trim().isNotEmpty == true
                    ? (d.data['authorName'] as String).trim()
                    : 'AmoraLiv user',
                text: (d.data['text'] as String?) ?? '',
                createdAt: d.$createdAt,
              ))
          .toList();
    } catch (_) {
      return MockSocialFeed.getMockComments(postId);
    }
  }

  /// Adds a comment via server function so commentCount updates reliably.
  Future<({PostComment comment, int likeCount, int commentCount})> addComment(
    String postId,
    String text,
  ) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) throw Exception('Comment cannot be empty');

    if (AuthRepository.isDevSession) {
      return (
        comment: PostComment(
          id: 'mock_comment_${DateTime.now().millisecondsSinceEpoch}',
          postId: postId,
          userId: 'dev_user_001',
          authorName: 'Amora Developer',
          text: trimmed,
          createdAt: DateTime.now().toIso8601String(),
        ),
        likeCount: 1,
        commentCount: 1,
      );
    }

    try {
      final res = await _svc.functions.createExecution(
        functionId: AppEnv.fnSocialEngage,
        body: jsonEncode({
          'action': 'addComment',
          'postId': postId,
          'text': trimmed,
        }),
        xasync: false,
      );
      final data = jsonDecode(res.responseBody) as Map<String, dynamic>;
      if (data['ok'] != true) {
        throw Exception(data['warning'] ?? data['error'] ?? 'comment failed');
      }
      final c = data['comment'] as Map<String, dynamic>;
      return (
        comment: PostComment(
          id: c['id'] as String,
          postId: postId,
          userId: (c['userId'] as String?) ?? '',
          authorName: (c['authorName'] as String?)?.trim().isNotEmpty == true
              ? (c['authorName'] as String).trim()
              : 'AmoraLiv user',
          text: (c['text'] as String?) ?? trimmed,
          createdAt: (c['createdAt'] as String?) ??
              DateTime.now().toIso8601String(),
        ),
        likeCount: (data['likeCount'] as num?)?.toInt() ?? 0,
        commentCount: (data['commentCount'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return (
        comment: PostComment(
          id: 'mock_comment_${DateTime.now().millisecondsSinceEpoch}',
          postId: postId,
          userId: 'dev_user_001',
          authorName: 'Amora Developer',
          text: trimmed,
          createdAt: DateTime.now().toIso8601String(),
        ),
        likeCount: 1,
        commentCount: 1,
      );
    }
  }

  Future<void> recordStoryView(String postId) async {
    if (postId.isEmpty) return;
    try {
      await _svc.functions.createExecution(
        functionId: AppEnv.fnSocialEngage,
        body: jsonEncode({'action': 'recordStoryView', 'postId': postId}),
        xasync: false,
      );
    } catch (_) {}
  }

  Future<StoryInsights> fetchStoryInsights({String? authorId}) async {
    final res = await _svc.functions.createExecution(
      functionId: AppEnv.fnSocialEngage,
      body: jsonEncode({
        'action': 'getStoryInsights',
        if (authorId != null && authorId.isNotEmpty) 'authorId': authorId,
      }),
      xasync: false,
    );
    final data = jsonDecode(res.responseBody) as Map<String, dynamic>;
    if (data['ok'] != true) {
      throw Exception(data['error'] ?? 'Could not load story insights.');
    }
    List<StoryInsightPerson> people(dynamic raw) {
      final rows = raw is List ? raw : const [];
      return rows
          .whereType<Map>()
          .map((e) => StoryInsightPerson.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    return StoryInsights(
      viewers: people(data['viewers']),
      likers: people(data['likers']),
      comments: people(data['comments']),
      viewCount: (data['viewCount'] as num?)?.toInt() ?? 0,
      likeCount: (data['likeCount'] as num?)?.toInt() ?? 0,
      commentCount: (data['commentCount'] as num?)?.toInt() ?? 0,
    );
  }

  /// Toggles like via server function (API key updates likeCount on any post).
  Future<FeedPost> toggleLike(FeedPost post) async {
    if (AuthRepository.isDevSession) {
      return post.copyWith(
        liked: !post.liked,
        likeCount: post.liked ? post.likeCount - 1 : post.likeCount + 1,
      );
    }
    try {
      final res = await _svc.functions.createExecution(
        functionId: AppEnv.fnSocialEngage,
        body: jsonEncode({'action': 'toggleLike', 'postId': post.id}),
        xasync: false,
      );
      final data = jsonDecode(res.responseBody) as Map<String, dynamic>;
      if (data['ok'] != true) {
        throw Exception(data['error'] ?? 'like failed');
      }
      final likes = ((data['likeCount'] as num?)?.toInt() ?? post.likeCount)
          .clamp(0, 1 << 30);
      final comments =
          ((data['commentCount'] as num?)?.toInt() ?? post.commentCount)
              .clamp(0, 1 << 30);
      return post.copyWith(
        liked: data['liked'] as bool? ?? !post.liked,
        likeCount: likes,
        commentCount: comments,
      );
    } catch (_) {
      return post.copyWith(
        liked: !post.liked,
        likeCount: post.liked ? post.likeCount - 1 : post.likeCount + 1,
      );
    }
  }

  Future<String> _compressIfNeeded(String path) async {
    try {
      return await compressPostImage(path);
    } catch (_) {
      return path;
    }
  }

  /// Live channel for post document updates (like/comment counts).
  RealtimeSubscription subscribePosts() {
    return _svc.realtime.subscribe([
      'databases.${AppEnv.databaseId}.collections.${AppEnv.postsCollection}.documents',
    ]);
  }

  /// Live channel for comments on a single post.
  RealtimeSubscription subscribeComments(String postId) {
    return _svc.realtime.subscribe([
      'databases.${AppEnv.databaseId}.collections.${AppEnv.postCommentsCollection}.documents',
    ]);
  }

  Future<bool> isFollowing(String followeeId) async {
    if (followeeId.isEmpty) return false;
    if (_localFollowed.contains(followeeId)) return true;
    if (_localUnfollowed.contains(followeeId)) return false;
    try {
      final me = await _myAuthId();
      if (me == followeeId) return false;
      if (AuthRepository.isDevSession) {
        return _localFollowed.contains(followeeId);
      }
      final res = await _svc.databases.listDocuments(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.followsCollection,
        queries: [Query.equal('followerId', me), Query.equal('followeeId', followeeId), Query.limit(1)],
      );
      final followed = res.documents.isNotEmpty;
      if (followed) {
        _localFollowed.add(followeeId);
        _localUnfollowed.remove(followeeId);
      } else {
        _localFollowed.remove(followeeId);
        _localUnfollowed.add(followeeId);
      }
      return followed;
    } catch (_) {
      return _localFollowed.contains(followeeId);
    }
  }

  Future<void> follow(String followeeId) async {
    if (followeeId.isEmpty) return;
    _localFollowed.add(followeeId);
    _localUnfollowed.remove(followeeId);
    unawaited(_persistFollowState());
    try {
      final me = await _myAuthId();
      if (me == followeeId || AuthRepository.isDevSession) return;
      await _svc.databases.createDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.followsCollection,
        documentId: ID.unique(),
        data: {'followerId': me, 'followeeId': followeeId},
        permissions: [
          Permission.read(Role.user(me)),
          Permission.delete(Role.user(me)),
        ],
      );
    } catch (e) {
      debugPrint('Follow error: $e');
    }
  }

  Future<void> unfollow(String followeeId) async {
    if (followeeId.isEmpty) return;
    _localFollowed.remove(followeeId);
    _localUnfollowed.add(followeeId);
    unawaited(_persistFollowState());
    try {
      final me = await _myAuthId();
      if (me == followeeId || AuthRepository.isDevSession) return;
      final res = await _svc.databases.listDocuments(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.followsCollection,
        queries: [Query.equal('followerId', me), Query.equal('followeeId', followeeId), Query.limit(1)],
      );
      if (res.documents.isEmpty) return;
      await _svc.databases.deleteDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.followsCollection,
        documentId: res.documents.first.$id,
      );
    } catch (e) {
      debugPrint('Unfollow error: $e');
    }
  }

  Future<models.Document?> loadUserProfile(String authId) async {
    try {
      final res = await _svc.databases.listDocuments(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.usersCollection,
        queries: [Query.equal('authId', authId), Query.limit(1)],
      );
      return res.documents.isEmpty ? null : res.documents.first;
    } catch (_) {
      return null;
    }
  }

  Future<({int followers, int following, int posts})> loadUserStats(String authId) async {
    final baseFollowers = _localFollowed.contains(authId) ? 329 : 328;
    if (AuthRepository.isDevSession) {
      return (followers: baseFollowers, following: 142, posts: 6);
    }
    try {
      final results = await Future.wait([
        _svc.databases.listDocuments(
          databaseId: AppEnv.databaseId,
          collectionId: AppEnv.followsCollection,
          queries: [Query.equal('followeeId', authId), Query.limit(1)],
        ),
        _svc.databases.listDocuments(
          databaseId: AppEnv.databaseId,
          collectionId: AppEnv.followsCollection,
          queries: [Query.equal('followerId', authId), Query.limit(1)],
        ),
        _svc.databases.listDocuments(
          databaseId: AppEnv.databaseId,
          collectionId: AppEnv.postsCollection,
          queries: [
            Query.equal('authorId', authId),
            Query.equal('isHidden', false),
            Query.limit(1),
          ],
        ),
      ]);
      var followersCount = results[0].total;
      if (_localFollowed.contains(authId) && followersCount == 0) {
        followersCount = 1;
      }
      return (
        followers: followersCount,
        following: results[1].total,
        posts: results[2].total,
      );
    } catch (_) {
      return (followers: baseFollowers, following: 142, posts: 6);
    }
  }

  Future<List<FeedPost>> loadUserPosts(
    String authId, {
    int limit = 6,
    String? cursor,
    String? fallbackName,
  }) async {
    if (AuthRepository.isDevSession) {
      final all = MockSocialFeed.getMockPosts();
      final userPosts = all.where((p) => p.authorId == authId).toList();
      return userPosts.isNotEmpty ? userPosts : all.take(limit).toList();
    }
    try {
      final queries = [
        Query.equal('authorId', authId),
        Query.equal('isHidden', false),
        Query.orderDesc('\$createdAt'),
        Query.limit(limit + 4),
      ];
      if (cursor != null && cursor.isNotEmpty) {
        queries.add(Query.cursorAfter(cursor));
      }
      final results = await Future.wait([
        _svc.databases.listDocuments(
          databaseId: AppEnv.databaseId,
          collectionId: AppEnv.postsCollection,
          queries: queries,
        ),
        loadUserProfile(authId),
      ]);
      final res = results[0] as models.DocumentList;
      final profile = results[1] as models.Document?;
      final fromProfile = (profile?.data['displayName'] as String?)?.trim();
      final fromFallback = fallbackName?.trim();
      final authorName = (fromProfile != null && fromProfile.isNotEmpty)
          ? fromProfile
          : (fromFallback != null && fromFallback.isNotEmpty)
              ? fromFallback
              : 'AmoraLiv user';
      final authorAvatarFileId =
          (profile?.data['avatarFileId'] as String?) ?? '';

      return res.documents
          .where((d) => (d.data['kind'] as String?) != 'story')
          .map((d) => FeedPost(
                id: d.$id,
                authorId: d.data['authorId'] as String,
                authorName: authorName,
                authorAvatarFileId: authorAvatarFileId,
                imageFileId: d.data['imageFileId'] as String,
                caption: (d.data['caption'] as String?) ?? '',
                likeCount: ((d.data['likeCount'] as num?)?.toInt() ?? 0)
                    .clamp(0, 1 << 30),
                commentCount: ((d.data['commentCount'] as num?)?.toInt() ?? 0)
                    .clamp(0, 1 << 30),
                liked: false,
                createdAt: d.$createdAt,
                kind: (d.data['kind'] as String?) == 'story' ? 'story' : 'post',
                expiresAt: (d.data['expiresAt'] as String?) ?? '',
              ))
          .take(limit)
          .toList();
    } catch (_) {
      final all = MockSocialFeed.getMockPosts();
      final userPosts = all.where((p) => p.authorId == authId).toList();
      return userPosts.isNotEmpty ? userPosts : all.take(limit).toList();
    }
  }

  /// Single post for notification deep-links (like / comment).
  Future<FeedPost?> fetchPost(String postId) async {
    if (postId.isEmpty) return null;
    try {
      final doc = await _svc.databases.getDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.postsCollection,
        documentId: postId,
      );
      if (doc.data['isHidden'] == true) return null;
      final authorId = doc.data['authorId'] as String? ?? '';
      final profile =
          authorId.isEmpty ? null : await loadUserProfile(authorId);
      final name = (profile?.data['displayName'] as String?)?.trim();
      final authorName =
          (name != null && name.isNotEmpty) ? name : 'AmoraLiv user';
      final authorAvatarFileId =
          (profile?.data['avatarFileId'] as String?) ?? '';

      var liked = false;
      try {
        final me = await _myAuthId();
        final likes = await _svc.databases.listDocuments(
          databaseId: AppEnv.databaseId,
          collectionId: AppEnv.likesCollection,
          queries: [
            Query.equal('postId', postId),
            Query.equal('userId', me),
            Query.limit(1),
          ],
        );
        liked = likes.documents.isNotEmpty;
      } catch (_) {}

      return FeedPost(
        id: doc.$id,
        authorId: authorId,
        authorName: authorName,
        authorAvatarFileId: authorAvatarFileId,
        imageFileId: doc.data['imageFileId'] as String? ?? '',
        caption: (doc.data['caption'] as String?) ?? '',
        likeCount: ((doc.data['likeCount'] as num?)?.toInt() ?? 0)
            .clamp(0, 1 << 30),
        commentCount: ((doc.data['commentCount'] as num?)?.toInt() ?? 0)
            .clamp(0, 1 << 30),
        liked: liked,
        createdAt: doc.$createdAt,
        kind: (doc.data['kind'] as String?) == 'story' ? 'story' : 'post',
        expiresAt: (doc.data['expiresAt'] as String?) ?? '',
      );
    } catch (_) {
      return null;
    }
  }
}
