import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BlockedUser {
  final String id;
  final String displayName;
  final String handle;
  final String? avatarAsset;
  final DateTime blockedAt;

  const BlockedUser({
    required this.id,
    required this.displayName,
    required this.handle,
    this.avatarAsset,
    required this.blockedAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'displayName': displayName,
    'handle': handle,
    'avatarAsset': avatarAsset,
    'blockedAt': blockedAt.toIso8601String(),
  };

  factory BlockedUser.fromJson(Map<String, dynamic> json) => BlockedUser(
    id: json['id'] as String? ?? '',
    displayName: json['displayName'] as String? ?? 'User',
    handle: json['handle'] as String? ?? '',
    avatarAsset: json['avatarAsset'] as String?,
    blockedAt: json['blockedAt'] != null
        ? DateTime.tryParse(json['blockedAt'] as String) ?? DateTime.now()
        : DateTime.now(),
  );
}

class BlockedUsersNotifier extends StateNotifier<List<BlockedUser>> {
  static const _key = 'amoraliv_blocked_users';

  BlockedUsersNotifier() : super(const []) {
    _hydrate();
  }

  Future<void> _hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_key) ?? const [];
      if (list.isEmpty) return;
      state = list
          .map((item) {
            try {
              return BlockedUser.fromJson(jsonDecode(item) as Map<String, dynamic>);
            } catch (_) {
              return null;
            }
          })
          .whereType<BlockedUser>()
          .toList();
    } catch (_) {}
  }

  Future<void> blockUser(BlockedUser user) async {
    if (user.id.isEmpty) return;
    if (state.any((u) => u.id == user.id)) return;
    final next = [...state, user];
    state = next;
    await _persist();
  }

  Future<void> unblockUser(String userId) async {
    final next = state.where((u) => u.id != userId).toList();
    state = next;
    await _persist();
  }

  bool isBlocked(String userId) => state.any((u) => u.id == userId);

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stringList = state.map((u) => jsonEncode(u.toJson())).toList();
      await prefs.setStringList(_key, stringList);
    } catch (_) {}
  }
}

final blockedUsersProvider =
    StateNotifierProvider<BlockedUsersNotifier, List<BlockedUser>>(
  (ref) => BlockedUsersNotifier(),
);
