import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/di/injector.dart';
import '../data/social_repository.dart';

final socialRepositoryProvider = Provider<SocialRepository>((_) => sl<SocialRepository>());

/// Bumped after composing a post/story from the bottom-bar plus.
final feedRefreshTickProvider = StateProvider<int>((ref) => 0);

/// Authors whose stories this device has opened (feed + profile rings).
class StorySeenNotifier extends StateNotifier<Set<String>> {
  static const _key = 'amoraliv_seen_story_authors';

  StorySeenNotifier() : super(const {}) {
    _hydrate();
  }

  Future<void> _hydrate() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? const [];
    if (list.isEmpty) return;
    state = list.toSet();
  }

  Future<void> mark(String authorId) async {
    if (authorId.isEmpty || state.contains(authorId)) return;
    state = {...state, authorId};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, state.toList());
  }
}

final storySeenProvider =
    StateNotifierProvider<StorySeenNotifier, Set<String>>(
  (ref) => StorySeenNotifier(),
);

/// Synchronized follow state across screens (Live Room, Profile, Feed, etc.).
class FollowingMapNotifier extends StateNotifier<Map<String, bool>> {
  final SocialRepository _repo;
  static const _followedPrefsKey = 'amoraliv_followed_user_ids';
  static const _unfollowedPrefsKey = 'amoraliv_unfollowed_user_ids';

  FollowingMapNotifier(this._repo) : super(const {}) {
    _hydrate();
  }

  Future<void> _hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final followedList = prefs.getStringList(_followedPrefsKey) ?? const [];
      final unfollowedList = prefs.getStringList(_unfollowedPrefsKey) ?? const [];
      final map = <String, bool>{};
      for (final id in unfollowedList) {
        if (id.isNotEmpty) map[id] = false;
      }
      for (final id in followedList) {
        if (id.isNotEmpty) map[id] = true;
      }
      if (mounted && map.isNotEmpty) {
        state = {...state, ...map};
      }
    } catch (_) {}
  }

  Future<void> _persist(String userId, bool isFollowing) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final followed = (prefs.getStringList(_followedPrefsKey) ?? const []).toSet();
      final unfollowed = (prefs.getStringList(_unfollowedPrefsKey) ?? const []).toSet();
      if (isFollowing) {
        followed.add(userId);
        unfollowed.remove(userId);
      } else {
        followed.remove(userId);
        unfollowed.add(userId);
      }
      await prefs.setStringList(_followedPrefsKey, followed.toList());
      await prefs.setStringList(_unfollowedPrefsKey, unfollowed.toList());
    } catch (_) {}
  }

  /// Sets follow state locally and invokes repository.
  void setFollowing(String userId, bool isFollowing) {
    if (userId.isEmpty) return;
    state = {...state, userId: isFollowing};
    _persist(userId, isFollowing);
    if (isFollowing) {
      _repo.follow(userId);
    } else {
      _repo.unfollow(userId);
    }
  }

  /// Toggles follow status reactively.
  Future<bool> toggle(String userId) async {
    if (userId.isEmpty) return false;
    final current = state[userId] ?? _repo.isLocallyFollowed(userId);
    final target = !current;
    state = {...state, userId: target};
    await _persist(userId, target);
    try {
      if (target) {
        await _repo.follow(userId);
      } else {
        await _repo.unfollow(userId);
      }
    } catch (_) {
      state = {...state, userId: current};
      await _persist(userId, current);
      return current;
    }
    return target;
  }

  /// Checks and returns follow status, syncing with repository if needed.
  Future<bool> check(String userId) async {
    if (userId.isEmpty) return false;
    if (state.containsKey(userId)) {
      return state[userId]!;
    }
    final isF = _repo.isLocallyFollowed(userId)
        ? true
        : (_repo.isLocallyUnfollowed(userId)
            ? false
            : await _repo.isFollowing(userId));
    if (mounted) {
      state = {...state, userId: isF};
    }
    return isF;
  }

  /// Immediately seeds in-memory status (e.g. from known live room or previous screen).
  void seedStatus(String userId, bool isFollowing) {
    if (userId.isEmpty) return;
    state = {...state, userId: isFollowing};
    _persist(userId, isFollowing);
  }
}

final followingMapProvider =
    StateNotifierProvider<FollowingMapNotifier, Map<String, bool>>(
  (ref) => FollowingMapNotifier(ref.watch(socialRepositoryProvider)),
);
