import 'package:flutter_riverpod/flutter_riverpod.dart';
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
}

class ChatFoldersNotifier extends StateNotifier<List<ChatFolder>> {
  ChatFoldersNotifier() : super(const []);

  void addFolder(String name, List<String> chatUserIds) {
    final newFolder = ChatFolder(
      id: 'folder_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      chatUserIds: chatUserIds,
      createdAt: DateTime.now(),
    );
    state = [...state, newFolder];
  }

  void removeFolder(String id) {
    state = state.where((f) => f.id != id).toList();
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
