import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/di/injector.dart';
import '../data/chat_repository.dart';

final chatRepositoryProvider = Provider<ChatRepository>((_) => sl<ChatRepository>());

class ChatFolder {
  final String id;
  final String name;
  final List<String> chatUserIds;
  final DateTime? createdAt;

  const ChatFolder({
    required this.id,
    required this.name,
    required this.chatUserIds,
    this.createdAt,
  });

  ChatFolder copyWith({
    String? id,
    String? name,
    List<String>? chatUserIds,
    DateTime? createdAt,
  }) {
    return ChatFolder(
      id: id ?? this.id,
      name: name ?? this.name,
      chatUserIds: chatUserIds ?? this.chatUserIds,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'chatUserIds': chatUserIds,
        'createdAt': createdAt?.toIso8601String(),
      };

  factory ChatFolder.fromJson(Map<String, dynamic> json) {
    final rawIds = (json['chatUserIds'] as List?) ?? const [];
    final rawCreatedAt = json['createdAt'] as String?;
    return ChatFolder(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      chatUserIds: rawIds.whereType<String>().where((e) => e.isNotEmpty).toList(),
      createdAt: rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt) : null,
    );
  }
}

class ChatFoldersNotifier extends StateNotifier<List<ChatFolder>> {
  ChatFoldersNotifier({bool loadPersisted = true}) : super(const []) {
    if (loadPersisted) {
      unawaited(_loadFromPrefs());
    }
  }

  static const String prefsKey = 'amoraliv_chat_folders_v1';
  bool _hasLocalMutation = false;

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(prefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final loaded = decoded
          .whereType<Map<String, dynamic>>()
          .map(ChatFolder.fromJson)
          .where((f) => f.id.isNotEmpty && f.name.isNotEmpty)
          .toList();
      if (loaded.isEmpty) return;
      if (!_hasLocalMutation) {
        state = loaded;
      } else {
        // Merge persisted folders with any created/updated earlier in this session.
        final existingIds = state.map((f) => f.id).toSet();
        state = [
          ...loaded.where((f) => !existingIds.contains(f.id)),
          ...state,
        ];
      }
    } catch (_) {}
  }

  Future<void> _saveToPrefs(List<ChatFolder> folders) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(folders.map((f) => f.toJson()).toList());
      await prefs.setString(prefsKey, encoded);
    } catch (_) {}
  }

  void _commit(List<ChatFolder> next) {
    _hasLocalMutation = true;
    state = next;
    unawaited(_saveToPrefs(next));
  }

  ChatFolder addFolder(String name, List<String> chatUserIds) {
    final trimmed = name.trim();
    final uniqueIds = chatUserIds.where((id) => id.isNotEmpty).toSet().toList();
    final newFolder = ChatFolder(
      id: 'folder_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      chatUserIds: uniqueIds,
      createdAt: DateTime.now(),
    );
    _commit([...state, newFolder]);
    return newFolder;
  }

  void updateFolderMembers(String folderId, List<String> chatUserIds) {
    final uniqueIds = chatUserIds.where((id) => id.isNotEmpty).toSet().toList();
    final next = [
      for (final f in state)
        if (f.id == folderId) f.copyWith(chatUserIds: uniqueIds) else f,
    ];
    _commit(next);
  }

  void addMembersToFolder(String folderId, List<String> userIds) {
    final toAdd = userIds.where((id) => id.isNotEmpty).toList();
    if (toAdd.isEmpty) return;
    final next = [
      for (final f in state)
        if (f.id == folderId)
          f.copyWith(chatUserIds: {...f.chatUserIds, ...toAdd}.toList())
        else
          f,
    ];
    _commit(next);
  }

  void removeMemberFromFolder(String folderId, String userId) {
    final next = [
      for (final f in state)
        if (f.id == folderId)
          f.copyWith(
            chatUserIds: f.chatUserIds.where((id) => id != userId).toList(),
          )
        else
          f,
    ];
    _commit(next);
  }

  void renameFolder(String folderId, String newName) {
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;
    final next = [
      for (final f in state)
        if (f.id == folderId) f.copyWith(name: trimmed) else f,
    ];
    _commit(next);
  }

  void removeFolder(String id) {
    _commit(state.where((f) => f.id != id).toList());
  }
}

final chatFoldersProvider =
    StateNotifierProvider<ChatFoldersNotifier, List<ChatFolder>>(
  (ref) => ChatFoldersNotifier(),
);

class ChatCreatorItem {
  final String id;
  final String name;
  final String? avatarUrl;
  final String? assetAvatar;
  final String bio;
  final bool isOnline;

  const ChatCreatorItem({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.assetAvatar,
    this.bio = 'Live creator on AmoraLiv ✨',
    this.isOnline = true,
  });
}

/// Curated creators available for messaging, matching user reference design
final defaultChatCreators = <ChatCreatorItem>[
  const ChatCreatorItem(
    id: 'creator_redge',
    name: '🎀REDGE🎸',
    assetAvatar: 'assets/images/live/live_host_01.jpg',
    bio: 'Music & Live Guitarist 🎸',
    isOnline: true,
  ),
  const ChatCreatorItem(
    id: 'creator_nicole',
    name: 'Nicole',
    assetAvatar: 'assets/images/live/live_host_02.jpg',
    bio: 'Model & Dancer ✨',
    isOnline: true,
  ),
  const ChatCreatorItem(
    id: 'user_aarohi',
    name: 'Aarohi Roy',
    assetAvatar: 'assets/images/live/live_host_03.jpg',
    bio: 'Artist & traveler 🎨 Living life in full color.',
    isOnline: true,
  ),
  const ChatCreatorItem(
    id: 'user_sophia',
    name: 'Sophia Loren',
    assetAvatar: 'assets/images/live/live_host_04.jpg',
    bio: 'Traveler & content creator ✨',
    isOnline: true,
  ),
  const ChatCreatorItem(
    id: 'user_elena',
    name: 'Elena Rostova',
    assetAvatar: 'assets/images/live/avatar_diana.jpg',
    bio: 'Singer & voice performer 🎤',
    isOnline: true,
  ),
  const ChatCreatorItem(
    id: 'user_tara',
    name: 'Tara Sharma',
    assetAvatar: 'assets/images/live/live_host_06.jpg',
    bio: 'Coffee first, everything else second ☕',
    isOnline: true,
  ),
  const ChatCreatorItem(
    id: 'user_ananya',
    name: 'Ananya Verma',
    assetAvatar: 'assets/images/live/live_host_05.jpg',
    bio: 'Beach lover, foodie, and sunset seeker 🌅',
    isOnline: false,
  ),
  const ChatCreatorItem(
    id: 'user_alex',
    name: 'Alex Rivera',
    assetAvatar: 'assets/images/live/avatar_paul.jpg',
    bio: 'Fitness and lifestyle creator 🏋️‍♂️',
    isOnline: false,
  ),
];

/// Suggested creators displayed on Chats alongside [defaultChatCreators].
final suggestedFolderCreators = <ChatCreatorItem>[
  const ChatCreatorItem(
    id: 'creator_alice',
    name: 'Alice',
    assetAvatar: 'assets/images/creator_alice.png',
    bio: 'I am open to match',
    isOnline: true,
  ),
  const ChatCreatorItem(
    id: 'creator_bob',
    name: 'Bob',
    assetAvatar: 'assets/images/creator_bob.png',
    bio: 'Open for chatting',
    isOnline: true,
  ),
];

/// Resolves a user/creator ID into a displayable [ChatCreatorItem].
ChatCreatorItem resolveChatUserItem(
  String userId, {
  List<ChatCreatorItem>? knownUsers,
  String? fallbackBio,
}) {
  if (knownUsers != null) {
    for (final u in knownUsers) {
      if (u.id == userId) return u;
    }
  }
  for (final c in defaultChatCreators) {
    if (c.id == userId) return c;
  }
  for (final c in suggestedFolderCreators) {
    if (c.id == userId) return c;
  }
  return ChatCreatorItem(
    id: userId,
    name: ChatRepository.nameFor(userId),
    avatarUrl: ChatRepository.avatarForMock(userId),
    assetAvatar: ChatRepository.assetAvatarFor(userId),
    bio: (fallbackBio != null && fallbackBio.isNotEmpty)
        ? fallbackBio
        : 'AmoraLiv member',
    isOnline: ChatRepository.isUserOnline(userId),
  );
}

/// Loads all selectable contacts (existing conversations first, then creators)
/// without duplicates for folder creation and member management.
Future<List<ChatCreatorItem>> loadFolderSelectableUsers(
  ChatRepository? repo,
) async {
  final seen = <String>{};
  final items = <ChatCreatorItem>[];

  if (repo != null) {
    try {
      final threads = await repo.listMyThreads(limit: 50);
      for (final t in threads) {
        if (t.otherAuthId.isEmpty ||
            t.otherAuthId == 'mock_amora' ||
            !seen.add(t.otherAuthId)) {
          continue;
        }
        String resolvedName = ChatRepository.nameFor(t.otherAuthId);
        try {
          resolvedName = await repo.displayNameFor(t.otherAuthId);
        } catch (_) {}
        final preview = t.lastMessagePreview?.trim();
        items.add(
          ChatCreatorItem(
            id: t.otherAuthId,
            name: resolvedName,
            avatarUrl: ChatRepository.avatarForMock(t.otherAuthId),
            assetAvatar: ChatRepository.assetAvatarFor(t.otherAuthId),
            bio: (preview != null && preview.isNotEmpty)
                ? preview
                : 'Recent conversation',
            isOnline: ChatRepository.isUserOnline(t.otherAuthId),
          ),
        );
      }
    } catch (_) {}
  }

  for (final creator in [...defaultChatCreators, ...suggestedFolderCreators]) {
    if (seen.add(creator.id)) {
      items.add(creator);
    }
  }
  return items;
}
