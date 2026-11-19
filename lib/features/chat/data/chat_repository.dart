import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';

class ChatThread {
  final String id;
  final String boyId;
  final String girlId;
  final String otherAuthId;
  final DateTime? lastMessageAt;
  final String? lastMessagePreview;
  final int unread;
  ChatThread({
    required this.id,
    required this.boyId,
    required this.girlId,
    required this.otherAuthId,
    this.lastMessageAt,
    this.lastMessagePreview,
    required this.unread,
  });
}

class ChatMessage {
  final String id;
  final String threadId;
  final String senderId;
  final String receiverId;
  final String? text;
  final String? mediaFileId;
  final DateTime createdAt;
  final String? chargeStatus;

  ChatMessage({
    required this.id,
    required this.threadId,
    required this.senderId,
    required this.receiverId,
    this.text,
    this.mediaFileId,
    required this.createdAt,
    this.chargeStatus,
  });

  factory ChatMessage.fromDoc(models.Document d) => ChatMessage(
        id: d.$id,
        threadId: d.data['threadId'] as String,
        senderId: d.data['senderId'] as String,
        receiverId: d.data['receiverId'] as String,
        text: d.data['text'] as String?,
        mediaFileId: d.data['mediaFileId'] as String?,
        chargeStatus: d.data['chargeStatus'] as String?,
        createdAt: DateTime.tryParse(d.$createdAt) ?? DateTime.now(),
      );

  bool get isSafetyNotice =>
      (text ?? '').startsWith('[AmoraLiv Safety]');
}

class ChatRepository {
  ChatRepository(this._svc);
  final AppwriteService _svc;

  /// TOGGLE FOR UI DESIGN:
  /// When true, provides rich sample conversations and mock messages so you can
  /// design and test the Chat UI without requiring Appwrite platform registration.
  /// Set to false (or delete mock blocks) once backend is registered.
  static const bool useMockChatData = true;

  static final List<ChatThread> _mockThreads = [
    ChatThread(
      id: 'mock_th_amora',
      boyId: 'my_auth_id',
      girlId: 'mock_amora',
      otherAuthId: 'mock_amora',
      lastMessagePreview: 'Welcome to Amora',
      lastMessageAt: DateTime.now().subtract(const Duration(minutes: 2)),
      unread: 0,
    ),
    ChatThread(
      id: 'mock_th_frank',
      boyId: 'my_auth_id',
      girlId: 'mock_frank',
      otherAuthId: 'mock_frank',
      lastMessagePreview: 'Hi there!',
      lastMessageAt: DateTime.now().subtract(const Duration(minutes: 15)),
      unread: 1,
    ),
    ChatThread(
      id: 'mock_th_grace',
      boyId: 'my_auth_id',
      girlId: 'mock_grace',
      otherAuthId: 'mock_grace',
      lastMessagePreview: 'How are you?',
      lastMessageAt: DateTime.now().subtract(const Duration(hours: 1)),
      unread: 0,
    ),
    ChatThread(
      id: 'mock_th_hank',
      boyId: 'mock_hank',
      girlId: 'my_auth_id',
      otherAuthId: 'mock_hank',
      lastMessagePreview: 'Let\'s chat!',
      lastMessageAt: DateTime.now().subtract(const Duration(hours: 2)),
      unread: 0,
    ),
    ChatThread(
      id: 'mock_th_ivy',
      boyId: 'my_auth_id',
      girlId: 'mock_ivy',
      otherAuthId: 'mock_ivy',
      lastMessagePreview: 'Good morning!',
      lastMessageAt: DateTime.now().subtract(const Duration(hours: 4)),
      unread: 0,
    ),
    ChatThread(
      id: 'mock_th_jack',
      boyId: 'mock_jack',
      girlId: 'my_auth_id',
      otherAuthId: 'mock_jack',
      lastMessagePreview: 'See you soon.',
      lastMessageAt: DateTime.now().subtract(const Duration(days: 1)),
      unread: 0,
    ),
  ];

  static final Map<String, List<ChatMessage>> _mockMessages = {
    'mock_th_amora': [
      ChatMessage(
        id: 'msg_amora_1',
        threadId: 'mock_th_amora',
        senderId: 'mock_amora',
        receiverId: 'my_auth_id',
        text: 'Welcome to Amora! Explore feeds, meet new friends, and enjoy live streaming 💖',
        createdAt: DateTime.now().subtract(const Duration(minutes: 2)),
        chargeStatus: 'free',
      ),
    ],
    'mock_th_frank': [
      ChatMessage(
        id: 'msg_frank_1',
        threadId: 'mock_th_frank',
        senderId: 'mock_frank',
        receiverId: 'my_auth_id',
        text: 'Hi there!',
        createdAt: DateTime.now().subtract(const Duration(minutes: 15)),
        chargeStatus: 'free',
      ),
    ],
    'mock_th_grace': [
      ChatMessage(
        id: 'msg_grace_1',
        threadId: 'mock_th_grace',
        senderId: 'mock_grace',
        receiverId: 'my_auth_id',
        text: 'How are you?',
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
        chargeStatus: 'free',
      ),
    ],
    'mock_th_hank': [
      ChatMessage(
        id: 'msg_hank_1',
        threadId: 'mock_th_hank',
        senderId: 'mock_hank',
        receiverId: 'my_auth_id',
        text: 'Let\'s chat!',
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
        chargeStatus: 'free',
      ),
    ],
    'mock_th_ivy': [
      ChatMessage(
        id: 'msg_ivy_1',
        threadId: 'mock_th_ivy',
        senderId: 'mock_ivy',
        receiverId: 'my_auth_id',
        text: 'Good morning!',
        createdAt: DateTime.now().subtract(const Duration(hours: 4)),
        chargeStatus: 'free',
      ),
    ],
    'mock_th_jack': [
      ChatMessage(
        id: 'msg_jack_1',
        threadId: 'mock_th_jack',
        senderId: 'mock_jack',
        receiverId: 'my_auth_id',
        text: 'See you soon.',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        chargeStatus: 'free',
      ),
    ],
  };

  static final Map<String, String> _mockNames = {
    'mock_amora': 'Amora',
    'mock_frank': 'Frank',
    'mock_grace': 'Grace',
    'mock_hank': 'Hank',
    'mock_ivy': 'Ivy',
    'mock_jack': 'Jack',
    // Suggested creators
    'creator_alice': 'Alice',
    'creator_bob': 'Bob',
    // Default chat creators
    'creator_redge': '🎀REDGE🎸',
    'creator_nicole': 'Nicole',
    'user_aarohi': 'Aarohi Roy',
    'user_sophia': 'Sophia Loren',
    'user_elena': 'Elena Rostova',
    'user_tara': 'Tara Sharma',
    'user_ananya': 'Ananya Verma',
    'user_alex': 'Alex Rivera',
  };

  static final Map<String, String> _mockAvatars = {
    'mock_frank': 'https://images.unsplash.com/photo-1513836279014-a89f7a76ae86?w=200&auto=format&fit=crop&q=80',
    'mock_grace': 'https://images.unsplash.com/photo-1518895949257-7621c3c786d7?w=200&auto=format&fit=crop&q=80',
    'mock_hank': 'https://images.unsplash.com/photo-1509198397868-475647b2a1e5?w=200&auto=format&fit=crop&q=80',
    'mock_ivy': 'https://images.unsplash.com/photo-1509316975850-ff9c5deb0cd9?w=200&auto=format&fit=crop&q=80',
    'mock_jack': 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?w=200&auto=format&fit=crop&q=80',
  };

  static final Map<String, String> _mockAssetAvatars = {
    'creator_alice': 'assets/images/creator_alice.png',
    'creator_bob': 'assets/images/creator_bob.png',
    'creator_redge': 'assets/images/live/live_host_01.jpg',
    'creator_nicole': 'assets/images/live/live_host_02.jpg',
    'user_aarohi': 'assets/images/live/live_host_03.jpg',
    'user_sophia': 'assets/images/live/live_host_04.jpg',
    'user_elena': 'assets/images/live/avatar_diana.jpg',
    'user_tara': 'assets/images/live/live_host_06.jpg',
    'user_ananya': 'assets/images/live/live_host_05.jpg',
    'user_alex': 'assets/images/live/avatar_paul.jpg',
  };

  static final Map<String, bool> _mockOnline = {
    'mock_amora': false,
    'mock_frank': true,
    'mock_grace': true,
    'mock_hank': true,
    'mock_ivy': true,
    'mock_jack': true,
    'creator_alice': true,
    'creator_bob': true,
    'creator_redge': true,
    'creator_nicole': true,
    'user_aarohi': true,
    'user_sophia': true,
    'user_elena': true,
    'user_tara': true,
    'user_ananya': false,
    'user_alex': false,
  };

  static final Map<String, bool> _mockLive = {
    'creator_redge': true,
    'creator_nicole': true,
    'user_aarohi': true,
    'user_sophia': false,
    'user_elena': false,
    'user_tara': false,
    'user_ananya': false,
    'user_alex': false,
    'mock_amora': false,
    'mock_frank': false,
    'mock_grace': true,
    'mock_hank': false,
    'mock_ivy': false,
    'mock_jack': false,
  };

  static String? avatarForMock(String authId) => _mockAvatars[authId];
  static String? assetAvatarFor(String authId) => _mockAssetAvatars[authId];
  static bool isUserOnline(String authId) {
    if (authId == 'mock_amora') return false;
    return _mockOnline[authId] ?? false;
  }

  static bool isUserLive(String authId) {
    return _mockLive[authId] ?? false;
  }

  static void registerChatPeer({
    required String authId,
    required String displayName,
    String? avatarUrl,
    String? assetAvatar,
    bool? isOnline,
  }) {
    if (displayName.trim().isNotEmpty && !displayName.startsWith('User ·')) {
      _mockNames[authId] = displayName.trim();
    }
    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      _mockAvatars[authId] = avatarUrl;
    }
    if (assetAvatar != null && assetAvatar.isNotEmpty) {
      _mockAssetAvatars[authId] = assetAvatar;
    }
    if (isOnline != null) {
      _mockOnline[authId] = isOnline;
    }
  }

  static void clearMessagesForThread(String threadId) {
    _mockMessages[threadId]?.clear();
    final idx = _mockThreads.indexWhere((t) => t.id == threadId);
    if (idx != -1) {
      final old = _mockThreads[idx];
      _mockThreads[idx] = ChatThread(
        id: old.id,
        boyId: old.boyId,
        girlId: old.girlId,
        otherAuthId: old.otherAuthId,
        lastMessageAt: null,
        lastMessagePreview: null,
        unread: 0,
      );
    }
  }

  static String nameFor(String authId) {
    if (authId.isEmpty) return 'Creator';
    if (_mockNames.containsKey(authId)) return _mockNames[authId]!;
    return _formatFriendlyName(authId);
  }

  static String _formatFriendlyName(String authId) {
    if (authId.startsWith('user_') || authId.startsWith('creator_')) {
      final raw = authId.replaceFirst('user_', '').replaceFirst('creator_', '');
      final parts = raw.split('_');
      final formatted = parts
          .where((p) => p.isNotEmpty)
          .map((p) => '${p[0].toUpperCase()}${p.substring(1)}')
          .join(' ');
      if (formatted.isNotEmpty) return formatted;
    }
    if (_mockNames.containsKey(authId)) return _mockNames[authId]!;
    return 'Creator';
  }

  /// In-memory cache of authId -> displayName so we don't refetch the users
  /// collection on every chat list render.
  final Map<String, String> _nameCache = {};

  Future<String> _myId() async {
    if (useMockChatData) return 'my_auth_id';
    try {
      return (await _svc.account.get()).$id;
    } catch (_) {
      return 'my_auth_id';
    }
  }

  /// Resolve a user's `displayName` from their `authId`. Cached in memory.
  Future<String> displayNameFor(String authId) async {
    if (authId.isEmpty) return 'Unknown';
    if (_mockNames.containsKey(authId)) {
      return _mockNames[authId]!;
    }
    final cached = _nameCache[authId];
    if (cached != null) return cached;
    try {
      final res = await _svc.databases.listDocuments(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.usersCollection,
        queries: [Query.equal('authId', authId), Query.limit(1)],
      );
      if (res.documents.isNotEmpty) {
        final name = (res.documents.first.data['displayName'] as String?)?.trim();
        if (name != null && name.isNotEmpty) {
          return _nameCache[authId] = name;
        }
      }
    } catch (_) {}

    final clean = nameFor(authId);
    return _nameCache[authId] = clean;
  }

  /// Deterministic Appwrite document id for a pair (≤36 chars).
  /// Prevents duplicate threads when both sides open chat at the same time.
  static String threadDocumentId(String a, String b) {
    var hash = 0x811c9dc5;
    final key = '$a|$b';
    for (final c in key.codeUnits) {
      hash ^= c;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    final h = hash.toRadixString(16).padLeft(8, '0');
    final left = a.length >= 12 ? a.substring(0, 12) : a.padRight(12, '0');
    final right = b.length >= 12 ? b.substring(0, 12) : b.padRight(12, '0');
    return 'th_${h}_$left$right';
  }

  ChatThread _threadFromDoc(models.Document d, String meId, String otherId) {
    return ChatThread(
      id: d.$id,
      boyId: d.data['boyId'] as String,
      girlId: d.data['girlId'] as String,
      otherAuthId: otherId,
      lastMessageAt: d.data['lastMessageAt'] != null
          ? DateTime.tryParse(d.data['lastMessageAt'])
          : null,
      lastMessagePreview: d.data['lastMessagePreview'] as String?,
      unread: 0,
    );
  }

  Future<ChatThread> _ensureThread({
    required String meId,
    required String otherId,
  }) async {
    final sorted = [meId, otherId]..sort();
    final slotA = sorted[0];
    final slotB = sorted[1];
    final candidateIds = <String>{
      threadDocumentId(slotA, slotB),
      threadDocumentId(meId, otherId),
      threadDocumentId(otherId, meId),
    };

    for (final docId in candidateIds) {
      try {
        final existing = await _svc.databases.getDocument(
          databaseId: AppEnv.databaseId,
          collectionId: AppEnv.chatThreadsCollection,
          documentId: docId,
        );
        return _threadFromDoc(existing, meId, otherId);
      } catch (_) {}
    }

    for (final pair in [
      (meId, otherId),
      (otherId, meId),
    ]) {
      final res = await _svc.databases.listDocuments(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.chatThreadsCollection,
        queries: [
          Query.equal('boyId', pair.$1),
          Query.equal('girlId', pair.$2),
          Query.limit(5),
        ],
      );
      if (res.documents.isNotEmpty) {
        final docs = [...res.documents]..sort((a, b) {
          final ad = DateTime.tryParse(
                (a.data['lastMessageAt'] as String?) ?? a.$createdAt,
              ) ??
              DateTime.fromMillisecondsSinceEpoch(0);
          final bd = DateTime.tryParse(
                (b.data['lastMessageAt'] as String?) ?? b.$createdAt,
              ) ??
              DateTime.fromMillisecondsSinceEpoch(0);
          return bd.compareTo(ad);
        });
        return _threadFromDoc(docs.first, meId, otherId);
      }
    }

    final docId = threadDocumentId(slotA, slotB);
    try {
      final created = await _svc.databases.createDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.chatThreadsCollection,
        documentId: docId,
        data: {
          'participants': [slotA, slotB],
          'boyId': slotA,
          'girlId': slotB,
        },
        permissions: [
          Permission.read(Role.users()),
          Permission.update(Role.users()),
        ],
      );
      return _threadFromDoc(created, meId, otherId);
    } catch (_) {
      final raced = await _svc.databases.getDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.chatThreadsCollection,
        documentId: docId,
      );
      return _threadFromDoc(raced, meId, otherId);
    }
  }

  Future<ChatThread> openThreadWith(
    String otherAuthId, {
    String? displayName,
    String? avatarUrl,
    String? assetAvatar,
    bool? isOnline,
  }) async {
    if (displayName != null && displayName.isNotEmpty) {
      registerChatPeer(
        authId: otherAuthId,
        displayName: displayName,
        avatarUrl: avatarUrl,
        assetAvatar: assetAvatar,
        isOnline: isOnline,
      );
    }
    if (useMockChatData) {
      final existing = _mockThreads.where((t) => t.otherAuthId == otherAuthId).firstOrNull;
      if (existing != null) return existing;
      final newThread = ChatThread(
        id: 'mock_th_${otherAuthId.hashCode.abs()}',
        boyId: 'my_auth_id',
        girlId: otherAuthId,
        otherAuthId: otherAuthId,
        lastMessagePreview: 'Say hi 👋',
        lastMessageAt: DateTime.now(),
        unread: 0,
      );
      _mockThreads.insert(0, newThread);
      return newThread;
    }
    final me = await _myId();
    if (otherAuthId == me) {
      throw Exception('You cannot message yourself.');
    }
    return _ensureThread(meId: me, otherId: otherAuthId);
  }

  Future<List<ChatThread>> listMyThreads({int limit = 12}) async {
    if (useMockChatData) {
      return List<ChatThread>.from(_mockThreads.take(limit));
    }
    final me = await _myId();
    final asBoy = await _svc.databases.listDocuments(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.chatThreadsCollection,
      queries: [Query.equal('boyId', me), Query.orderDesc('lastMessageAt'), Query.limit(limit)],
    );
    final asGirl = await _svc.databases.listDocuments(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.chatThreadsCollection,
      queries: [Query.equal('girlId', me), Query.orderDesc('lastMessageAt'), Query.limit(limit)],
    );
    final all = [...asBoy.documents, ...asGirl.documents];
    all.sort((a, b) {
      final ad = DateTime.tryParse((a.data['lastMessageAt'] ?? '') as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bd = DateTime.tryParse((b.data['lastMessageAt'] ?? '') as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bd.compareTo(ad);
    });

    // Collapse legacy duplicates (same boy+girl pair created before we used
    // deterministic document IDs) — keep the most recently active thread.
    final seenPairs = <String>{};
    final threads = <ChatThread>[];
    for (final d in all) {
      final boyId = d.data['boyId'] as String;
      final girlId = d.data['girlId'] as String;
      final pairKey = '$boyId|$girlId';
      if (!seenPairs.add(pairKey)) continue;
      final other = boyId == me ? girlId : boyId;
      threads.add(ChatThread(
        id: d.$id,
        boyId: boyId,
        girlId: girlId,
        otherAuthId: other,
        lastMessageAt: d.data['lastMessageAt'] != null
            ? DateTime.tryParse(d.data['lastMessageAt'])
            : null,
        lastMessagePreview: d.data['lastMessagePreview'] as String?,
        unread: (me == boyId ? d.data['boyUnread'] : d.data['girlUnread']) as int? ?? 0,
      ));
    }
    return threads.take(limit).toList();
  }

  Future<List<ChatMessage>> loadMessages(String threadId, {int limit = 50}) async {
    if (useMockChatData) {
      final list = _mockMessages[threadId] ?? [
        ChatMessage(
          id: 'msg_def_1',
          threadId: threadId,
          senderId: 'other',
          receiverId: 'my_auth_id',
          text: 'Hey! Glad we connected. How is your day going? 😊',
          createdAt: DateTime.now().subtract(const Duration(minutes: 10)),
          chargeStatus: 'free',
        ),
      ];
      return List<ChatMessage>.from(list);
    }
    final res = await _svc.databases.listDocuments(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.chatMessagesCollection,
      queries: [
        Query.equal('threadId', threadId),
        Query.orderDesc('\$createdAt'),
        Query.limit(limit),
      ],
    );
    return res.documents.map(ChatMessage.fromDoc).toList().reversed.toList();
  }

  Future<int> messageCoinCost() async => 0;

  Future<int> myCoinBalance() async {
    if (useMockChatData) return 500;
    final me = await _myId();
    final res = await _svc.databases.listDocuments(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.walletsCollection,
      queries: [Query.equal('userId', me), Query.limit(1)],
    );
    if (res.documents.isEmpty) return 0;
    return (res.documents.first.data['coinBalance'] as int?) ?? 0;
  }

  Future<ChatMessage?> getMessage(String messageId) async {
    if (useMockChatData) return null;
    try {
      final doc = await _svc.databases.getDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.chatMessagesCollection,
        documentId: messageId,
      );
      return ChatMessage.fromDoc(doc);
    } on AppwriteException catch (e) {
      if (e.code == 404) return null;
      rethrow;
    }
  }

  /// Waits until charge function marks the message charged/free, or deleted.
  Future<ChatMessage?> awaitChargeResult(
    String messageId, {
    Duration timeout = const Duration(seconds: 20),
  }) async {
    if (useMockChatData) return null;
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      final msg = await getMessage(messageId);
      if (msg == null) return null; // deleted (usually insufficient coins)
      final status = msg.chargeStatus;
      if (status == 'charged' || status == 'free') return msg;
      await Future<void>.delayed(const Duration(milliseconds: 350));
    }
    return getMessage(messageId);
  }

  Future<ChatMessage> sendMessage({
    required ChatThread thread,
    required String text,
    String? mediaFileId,
  }) async {
    if (useMockChatData) {
      final me = await _myId();
      final msg = ChatMessage(
        id: 'mock_msg_${DateTime.now().microsecondsSinceEpoch}',
        threadId: thread.id,
        senderId: me,
        receiverId: thread.otherAuthId,
        text: text,
        mediaFileId: mediaFileId,
        createdAt: DateTime.now(),
        chargeStatus: 'free',
      );
      final list = _mockMessages.putIfAbsent(thread.id, () => []);
      list.add(msg);
      final idx = _mockThreads.indexWhere((t) => t.id == thread.id);
      if (idx >= 0) {
        final old = _mockThreads[idx];
        final preview = text.startsWith('[Photo]')
            ? '📷 Photo'
            : (text.startsWith('[Voice]')
                ? '🎤 Voice'
                : (text.startsWith('[GIF]') ? '🎬 GIF' : text));
        _mockThreads[idx] = ChatThread(
          id: old.id,
          boyId: old.boyId,
          girlId: old.girlId,
          otherAuthId: old.otherAuthId,
          lastMessageAt: DateTime.now(),
          lastMessagePreview: preview,
          unread: 0,
        );
      }
      return msg;
    }
    final me = await _myId();
    final receiverId = me == thread.boyId ? thread.girlId : thread.boyId;
    final doc = await _svc.databases.createDocument(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.chatMessagesCollection,
      documentId: ID.unique(),
      data: {
        'threadId': thread.id,
        'senderId': me,
        'receiverId': receiverId,
        'text': text,
        'mediaFileId': ?mediaFileId,
        'chargeStatus': 'pending',
      },
      permissions: [
        Permission.read(Role.users()),
      ],
    );

    return ChatMessage.fromDoc(doc);
  }

  Future<String?> _uploadChatMedia(String filePath) async {
    if (useMockChatData) return filePath;
    try {
      final me = await _myId();
      final file = await _svc.storage.createFile(
        bucketId: AppEnv.chatMediaBucket,
        fileId: ID.unique(),
        file: InputFile.fromPath(path: filePath),
        permissions: [
          Permission.read(Role.users()),
          Permission.update(Role.user(me)),
          Permission.delete(Role.user(me)),
        ],
      );
      return file.$id;
    } catch (_) {
      return filePath;
    }
  }

  Future<ChatMessage> sendPhotoMessage({
    required ChatThread thread,
    required String filePath,
  }) async {
    final uploadedFileId = await _uploadChatMedia(filePath);
    return sendMessage(
      thread: thread,
      text: '[Photo] $filePath',
      mediaFileId: uploadedFileId,
    );
  }

  Future<ChatMessage> sendVoiceMessage({
    required ChatThread thread,
    required String filePath,
    required int durationSec,
  }) async {
    final uploadedFileId = await _uploadChatMedia(filePath);
    return sendMessage(
      thread: thread,
      text: '[Voice] $durationSec',
      mediaFileId: uploadedFileId,
    );
  }

  void receiveMockMessage({
    required String threadId,
    required String senderId,
    required String text,
  }) {
    final msg = ChatMessage(
      id: 'reply_${DateTime.now().microsecondsSinceEpoch}',
      threadId: threadId,
      senderId: senderId,
      receiverId: 'my_auth_id',
      text: text,
      createdAt: DateTime.now(),
      chargeStatus: 'free',
    );
    final list = _mockMessages.putIfAbsent(threadId, () => []);
    list.add(msg);
    final idx = _mockThreads.indexWhere((t) => t.id == threadId);
    if (idx >= 0) {
      final old = _mockThreads[idx];
      _mockThreads[idx] = ChatThread(
        id: old.id,
        boyId: old.boyId,
        girlId: old.girlId,
        otherAuthId: old.otherAuthId,
        lastMessageAt: DateTime.now(),
        lastMessagePreview: text,
        unread: 0,
      );
    }
  }

  /// Realtime subscription for a specific thread.
  RealtimeSubscription subscribeToThread(String threadId) {
    return _svc.realtime.subscribe([
      'databases.${AppEnv.databaseId}.collections.${AppEnv.chatMessagesCollection}.documents',
    ]);
  }
}
