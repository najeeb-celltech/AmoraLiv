import 'dart:convert';

import 'package:appwrite/appwrite.dart' hide Permission;

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';

class LiveRoom {
  final String id;
  final String hostId;
  final String hostName;
  final String hostAvatarFileId;
  final String? avatarAsset;
  final String? assetFallback;
  final String title;
  final String mode;
  final String status;
  final String zegoRoomId;
  final int viewerCount;
  final List<String> coHostIds;
  final String startedAt;
  final double? distanceKm;
  final CoinRace? race;
  final LiveGift? entryGift;
  final int? diamondCount;

  LiveRoom({
    required this.id,
    required this.hostId,
    required this.hostName,
    required this.hostAvatarFileId,
    this.avatarAsset,
    this.assetFallback,
    required this.title,
    required this.mode,
    required this.status,
    required this.zegoRoomId,
    required this.viewerCount,
    required this.coHostIds,
    required this.startedAt,
    this.distanceKm,
    this.race,
    this.entryGift,
    this.diamondCount,
  });

  bool get isGroup => mode == 'group';
  bool get isLive => status == 'live';
  bool get isPremium => mode == 'premium' || entryGift != null;

  int get effectiveDiamonds {
    if (diamondCount != null && diamondCount! > 0) return diamondCount!;
    final hash = id.isNotEmpty ? id.hashCode.abs() : hostName.hashCode.abs();
    return 4500 + (hash % 8000);
  }

  LiveRoom copyWith({
    String? id,
    String? hostId,
    String? hostName,
    String? hostAvatarFileId,
    String? avatarAsset,
    String? assetFallback,
    String? title,
    String? mode,
    String? status,
    String? zegoRoomId,
    int? viewerCount,
    List<String>? coHostIds,
    String? startedAt,
    double? distanceKm,
    CoinRace? race,
    LiveGift? entryGift,
    int? diamondCount,
  }) {
    return LiveRoom(
      id: id ?? this.id,
      hostId: hostId ?? this.hostId,
      hostName: hostName ?? this.hostName,
      hostAvatarFileId: hostAvatarFileId ?? this.hostAvatarFileId,
      avatarAsset: avatarAsset ?? this.avatarAsset,
      assetFallback: assetFallback ?? this.assetFallback,
      title: title ?? this.title,
      mode: mode ?? this.mode,
      status: status ?? this.status,
      zegoRoomId: zegoRoomId ?? this.zegoRoomId,
      viewerCount: viewerCount ?? this.viewerCount,
      coHostIds: coHostIds ?? this.coHostIds,
      startedAt: startedAt ?? this.startedAt,
      distanceKm: distanceKm ?? this.distanceKm,
      race: race ?? this.race,
      entryGift: entryGift ?? this.entryGift,
      diamondCount: diamondCount ?? this.diamondCount,
    );
  }

  factory LiveRoom.fromJson(Map<String, dynamic> j) => LiveRoom(
        id: j['id'] as String,
        hostId: j['hostId'] as String? ?? '',
        hostName: (j['hostName'] as String?)?.trim().isNotEmpty == true
            ? (j['hostName'] as String).trim()
            : 'AmoraLiv user',
        hostAvatarFileId: (j['hostAvatarFileId'] as String?) ?? '',
        avatarAsset: j['avatarAsset'] as String?,
        assetFallback: j['assetFallback'] as String?,
        title: (j['title'] as String?)?.trim().isNotEmpty == true
            ? (j['title'] as String).trim()
            : 'Live',
        mode: (j['mode'] as String?) == 'group'
            ? 'group'
            : ((j['mode'] as String?) == 'premium' ? 'premium' : 'solo'),
        status: (j['status'] as String?) ?? 'live',
        zegoRoomId: j['zegoRoomId'] as String? ?? '',
        viewerCount: ((j['viewerCount'] as num?)?.toInt() ?? 0).clamp(0, 1 << 20),
        coHostIds: ((j['coHostIds'] as List?) ?? const [])
            .map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList(),
        startedAt: (j['startedAt'] as String?) ?? '',
        distanceKm: (j['distanceKm'] as num?)?.toDouble(),
        diamondCount: (j['diamondCount'] as num?)?.toInt() ??
            (j['diamonds'] as num?)?.toInt(),
        race: () {
          if (j['race'] is! Map) return null;
          final r = CoinRace.fromJson(Map<String, dynamic>.from(j['race'] as Map));
          return r.id.isEmpty ? null : r;
        }(),
        entryGift: () {
          if (j['entryGift'] is! Map) return null;
          try {
            final g = LiveGift.fromJson(Map<String, dynamic>.from(j['entryGift'] as Map));
            return g.id.isEmpty ? null : g;
          } catch (_) {
            return null;
          }
        }(),
      );
}

class LiveGift {
  final String id;
  final String name;
  final String emoji;
  final int coinCost;
  final String color;

  LiveGift({
    required this.id,
    required this.name,
    required this.emoji,
    required this.coinCost,
    required this.color,
  });

  factory LiveGift.fromJson(Map<String, dynamic> j) => LiveGift(
        id: j['id'] as String,
        name: (j['name'] as String?) ?? 'Gift',
        emoji: (j['emoji'] as String?) ?? '🎁',
        coinCost: ((j['coinCost'] as num?)?.toInt() ?? 0).clamp(0, 1 << 20),
        color: (j['color'] as String?) ?? '#f12cce',
      );
}

class CoinRacer {
  final String userId;
  final String displayName;
  final String avatarFileId;
  final int coins;
  CoinRacer({
    required this.userId,
    required this.displayName,
    this.avatarFileId = '',
    required this.coins,
  });

  factory CoinRacer.fromJson(Map<String, dynamic> j) => CoinRacer(
        userId: (j['userId'] as String?) ?? '',
        displayName: (j['displayName'] as String?)?.trim().isNotEmpty == true
            ? (j['displayName'] as String).trim()
            : 'AmoraLiv user',
        avatarFileId: (j['avatarFileId'] as String?) ?? '',
        coins: (j['coins'] as num?)?.toInt() ?? 0,
      );
}

class CoinRace {
  final String id;
  final String status;
  final String startedAt;
  final String endsAt;
  final int durationSec;
  final int targetCoins;
  final String startedBy;
  final String startedByName;
  final List<CoinRacer> racers;
  final String winnerId;
  final String winnerName;

  CoinRace({
    required this.id,
    required this.status,
    required this.startedAt,
    required this.endsAt,
    required this.durationSec,
    required this.targetCoins,
    required this.startedBy,
    required this.startedByName,
    required this.racers,
    required this.winnerId,
    required this.winnerName,
  });

  bool get isActive => status == 'active';
  bool get isEnded => status == 'ended';

  DateTime? get endsAtTime => DateTime.tryParse(endsAt);

  Duration remaining([DateTime? now]) {
    final end = endsAtTime;
    if (end == null) return Duration.zero;
    final left = end.difference(now ?? DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  bool isRacer(String userId) => racers.any((r) => r.userId == userId);

  CoinRacer? get leader {
    if (racers.isEmpty) return null;
    final sorted = [...racers]..sort((a, b) => b.coins.compareTo(a.coins));
    return sorted.first;
  }

  int get maxCoins {
    var m = 0;
    for (final r in racers) {
      if (r.coins > m) m = r.coins;
    }
    return m;
  }

  factory CoinRace.fromJson(Map<String, dynamic>? j) {
    if (j == null || j.isEmpty) {
      return CoinRace(
        id: '',
        status: '',
        startedAt: '',
        endsAt: '',
        durationSec: 90,
        targetCoins: 500,
        startedBy: '',
        startedByName: '',
        racers: const [],
        winnerId: '',
        winnerName: '',
      );
    }
    return CoinRace(
      id: (j['id'] as String?) ?? '',
      status: (j['status'] as String?) ?? '',
      startedAt: (j['startedAt'] as String?) ?? '',
      endsAt: (j['endsAt'] as String?) ?? '',
      durationSec: (j['durationSec'] as num?)?.toInt() ?? 90,
      targetCoins: (j['targetCoins'] as num?)?.toInt() ?? 500,
      startedBy: (j['startedBy'] as String?) ?? '',
      startedByName: (j['startedByName'] as String?) ?? '',
      racers: ((j['racers'] as List?) ?? const [])
          .map((e) => CoinRacer.fromJson(Map<String, dynamic>.from(e as Map)))
          .where((r) => r.userId.isNotEmpty)
          .toList(),
      winnerId: (j['winnerId'] as String?) ?? '',
      winnerName: (j['winnerName'] as String?) ?? '',
    );
  }
}

class LiveUserHit {
  final String authId;
  final String displayName;
  final String avatarFileId;

  LiveUserHit({
    required this.authId,
    required this.displayName,
    required this.avatarFileId,
  });

  factory LiveUserHit.fromJson(Map<String, dynamic> j) => LiveUserHit(
        authId: (j['authId'] as String?) ?? '',
        displayName: (j['displayName'] as String?)?.trim().isNotEmpty == true
            ? (j['displayName'] as String).trim()
            : 'AmoraLiv user',
        avatarFileId: (j['avatarFileId'] as String?) ?? '',
      );
}

class LiveRepository {
  LiveRepository(this._svc);
  final AppwriteService _svc;

  String avatarUrl(String? fileId) =>
      _svc.filePreview(AppEnv.avatarsBucket, fileId, width: 160, quality: 70);

  Future<Map<String, dynamic>> _exec(Map<String, dynamic> body) async {
    final res = await _svc.functions.createExecution(
      functionId: AppEnv.fnLiveSession,
      body: jsonEncode(body),
      xasync: false,
    );
    Map<String, dynamic> data;
    try {
      final raw = res.responseBody.trim();
      if (raw.isEmpty) throw const FormatException('empty');
      data = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      throw Exception('Live request failed. Try again.');
    }
    if (data['ok'] != true) {
      throw Exception(data['warning'] ?? data['error'] ?? 'live failed');
    }
    return data;
  }

  Future<({List<LiveRoom> rooms, String? nextCursor})> listRooms({
    String scope = 'explore',
    double? lat,
    double? lng,
    int limit = 4,
    String? cursor,
  }) async {
    final data = await _exec({
      'action': 'list',
      'scope': scope,
      'limit': limit,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      'lat': ?lat,
      'lng': ?lng,
    });
    return (
      rooms: ((data['rooms'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(LiveRoom.fromJson)
          .toList(),
      nextCursor: (data['nextCursor'] as String?)?.isNotEmpty == true
          ? data['nextCursor'] as String
          : null,
    );
  }

  Future<List<LiveGift>> catalog() async {
    final data = await _exec({'action': 'catalog'});
    return ((data['gifts'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(LiveGift.fromJson)
        .toList();
  }

  Future<LiveRoom> startRoom({
    required String mode,
    String title = '',
    double? lat,
    double? lng,
  }) async {
    final data = await _exec({
      'action': 'start',
      'mode': mode,
      'title': title,
      'lat': ?lat,
      'lng': ?lng,
    });
    return LiveRoom.fromJson(data['room'] as Map<String, dynamic>);
  }

  Future<void> endRoom(String roomId) async {
    await _exec({'action': 'end', 'roomId': roomId});
  }

  /// Returns true when the server considers the room no longer live, so the
  /// caller can close the room instead of streaming into nothing.
  Future<bool> heartbeat(
    String roomId, {
    int? viewerCount,
    List<String>? coHostIds,
  }) async {
    final data = await _exec({
      'action': 'heartbeat',
      'roomId': roomId,
      'viewerCount': ?viewerCount,
      'coHostIds': ?coHostIds,
    });
    return data['ended'] == true;
  }

  Future<LiveRoom> getRoom(String roomId) async {
    final data = await _exec({'action': 'get', 'roomId': roomId});
    return LiveRoom.fromJson(data['room'] as Map<String, dynamic>);
  }

  Future<List<LiveUserHit>> searchUsers(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final data = await _exec({'action': 'searchUsers', 'query': q});
    return ((data['users'] as List?) ?? const [])
        .cast<Map<String, dynamic>>()
        .map(LiveUserHit.fromJson)
        .where((u) => u.authId.isNotEmpty)
        .toList();
  }

  Future<void> inviteToStage(String roomId, String inviteeId) async {
    await _exec({
      'action': 'inviteStage',
      'roomId': roomId,
      'inviteeId': inviteeId,
    });
  }

  Future<List<String>> joinStage(String roomId) async {
    final data = await _exec({'action': 'joinStage', 'roomId': roomId});
    return ((data['coHostIds'] as List?) ?? const [])
        .map((e) => e.toString())
        .toList();
  }

  Future<void> leaveStage(String roomId) async {
    await _exec({'action': 'leaveStage', 'roomId': roomId});
  }

  Future<({String id, String authorName, String text})> comment(
    String roomId,
    String text,
  ) async {
    final data = await _exec({
      'action': 'comment',
      'roomId': roomId,
      'text': text,
    });
    final c = data['comment'] as Map<String, dynamic>? ?? {};
    return (
      id: (c['id'] as String?) ?? '',
      authorName: (c['authorName'] as String?) ?? 'AmoraLiv user',
      text: (c['text'] as String?) ?? text,
    );
  }

  RealtimeSubscription subscribeComments(String roomId) {
    return _svc.realtime.subscribe([
      'databases.${AppEnv.databaseId}.collections.${AppEnv.liveCommentsCollection}.documents',
    ]);
  }

  RealtimeSubscription subscribeRoom(String roomId) {
    return _svc.realtime.subscribe([
      'databases.${AppEnv.databaseId}.collections.${AppEnv.liveRoomsCollection}.documents.$roomId',
    ]);
  }

  CoinRace? _raceOf(Map<String, dynamic> data) {
    final raw = data['race'];
    if (raw is! Map) return null;
    final race = CoinRace.fromJson(Map<String, dynamic>.from(raw));
    if (race.id.isEmpty && !race.isActive && !race.isEnded) return null;
    return race;
  }

  Future<CoinRace> startRace(
    String roomId, {
    int durationSec = 90,
    int targetCoins = 500,
  }) async {
    final data = await _exec({
      'action': 'startRace',
      'roomId': roomId,
      'durationSec': durationSec,
      'targetCoins': targetCoins,
    });
    return _raceOf(data) ?? CoinRace.fromJson(null);
  }

  Future<CoinRace> joinRace(String roomId) async {
    final data = await _exec({'action': 'joinRace', 'roomId': roomId});
    return _raceOf(data) ?? CoinRace.fromJson(null);
  }

  Future<CoinRace> endRace(String roomId) async {
    final data = await _exec({'action': 'endRace', 'roomId': roomId});
    return _raceOf(data) ?? CoinRace.fromJson(null);
  }

  Future<({String emoji, String name, String senderName, int coinCost, CoinRace? race})>
      sendGift(String roomId, String giftId, {String? recipientId}) async {
    final data = await _exec({
      'action': 'sendGift',
      'roomId': roomId,
      'giftId': giftId,
      if (recipientId != null && recipientId.isNotEmpty) 'recipientId': recipientId,
    });
    final g = data['gift'] as Map<String, dynamic>? ?? {};
    return (
      emoji: (g['emoji'] as String?) ?? '🎁',
      name: (g['name'] as String?) ?? 'Gift',
      senderName: (g['senderName'] as String?) ?? 'Someone',
      coinCost: ((g['coinCost'] as num?)?.toInt() ?? 0),
      race: _raceOf(data),
    );
  }
}
