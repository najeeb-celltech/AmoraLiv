import 'dart:async';
import 'dart:convert';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';

enum LeaderboardWindow { daily, weekly, monthly, lifetime }

extension LeaderboardWindowX on LeaderboardWindow {
  String get label => switch (this) {
        LeaderboardWindow.daily => 'Daily',
        LeaderboardWindow.weekly => 'Weekly',
        LeaderboardWindow.monthly => 'Monthly',
        LeaderboardWindow.lifetime => 'Lifetime',
      };

  String get emptyHint => switch (this) {
        LeaderboardWindow.daily =>
          'Gifts received in live rooms today will show up here.',
        LeaderboardWindow.weekly =>
          'Coins received this week will rank here.',
        LeaderboardWindow.monthly =>
          'Coins received this month will rank here.',
        LeaderboardWindow.lifetime =>
          'The more coins people receive, the higher they climb.',
      };
}

class LeaderboardEntry {
  final int rank;
  final String userId;
  final String displayName;
  final String avatarFileId;
  final int coins;

  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.displayName,
    required this.avatarFileId,
    required this.coins,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> j) => LeaderboardEntry(
        rank: (j['rank'] as num?)?.toInt() ?? 0,
        userId: (j['userId'] as String?) ?? '',
        displayName: (j['displayName'] as String?)?.trim().isNotEmpty == true
            ? (j['displayName'] as String).trim()
            : 'AmoraLiv user',
        avatarFileId: (j['avatarFileId'] as String?) ?? '',
        coins: (j['coins'] as num?)?.toInt() ?? 0,
      );

  bool get placed => rank > 0 && coins > 0;
}

class LeaderboardMe {
  final LeaderboardEntry received;
  const LeaderboardMe({required this.received});
}

class LeaderboardSnapshot {
  final DateTime generatedAt;
  final List<LeaderboardEntry> dailyReceived;
  final List<LeaderboardEntry> weeklyReceived;
  final List<LeaderboardEntry> monthlyReceived;
  final List<LeaderboardEntry> lifetimeReceived;
  final LeaderboardMe dailyMe;
  final LeaderboardMe weeklyMe;
  final LeaderboardMe monthlyMe;
  final LeaderboardMe lifetimeMe;

  const LeaderboardSnapshot({
    required this.generatedAt,
    required this.dailyReceived,
    required this.weeklyReceived,
    required this.monthlyReceived,
    required this.lifetimeReceived,
    required this.dailyMe,
    required this.weeklyMe,
    required this.monthlyMe,
    required this.lifetimeMe,
  });

  List<LeaderboardEntry> rows(LeaderboardWindow window) => switch (window) {
        LeaderboardWindow.daily => dailyReceived,
        LeaderboardWindow.weekly => weeklyReceived,
        LeaderboardWindow.monthly => monthlyReceived,
        LeaderboardWindow.lifetime => lifetimeReceived,
      };

  LeaderboardEntry me(LeaderboardWindow window) => switch (window) {
        LeaderboardWindow.daily => dailyMe.received,
        LeaderboardWindow.weekly => weeklyMe.received,
        LeaderboardWindow.monthly => monthlyMe.received,
        LeaderboardWindow.lifetime => lifetimeMe.received,
      };

  LeaderboardSnapshot merge(
    LeaderboardSnapshot incoming,
    Set<LeaderboardWindow> filled,
  ) {
    return LeaderboardSnapshot(
      generatedAt: incoming.generatedAt,
      dailyReceived:
          filled.contains(LeaderboardWindow.daily) ? incoming.dailyReceived : dailyReceived,
      weeklyReceived:
          filled.contains(LeaderboardWindow.weekly) ? incoming.weeklyReceived : weeklyReceived,
      monthlyReceived:
          filled.contains(LeaderboardWindow.monthly) ? incoming.monthlyReceived : monthlyReceived,
      lifetimeReceived: filled.contains(LeaderboardWindow.lifetime)
          ? incoming.lifetimeReceived
          : lifetimeReceived,
      dailyMe: filled.contains(LeaderboardWindow.daily) ? incoming.dailyMe : dailyMe,
      weeklyMe: filled.contains(LeaderboardWindow.weekly) ? incoming.weeklyMe : weeklyMe,
      monthlyMe: filled.contains(LeaderboardWindow.monthly) ? incoming.monthlyMe : monthlyMe,
      lifetimeMe:
          filled.contains(LeaderboardWindow.lifetime) ? incoming.lifetimeMe : lifetimeMe,
    );
  }
}

class LeaderboardRepository {
  final AppwriteService _svc;
  LeaderboardRepository(this._svc);

  LeaderboardSnapshot? _cached;
  DateTime? _cachedAt;
  final Set<LeaderboardWindow> _ready = {};
  final Map<LeaderboardWindow, Future<LeaderboardSnapshot>> _inflight = {};
  static const _ttl = Duration(seconds: 90);

  String avatarUrl(String? fileId) =>
      _svc.filePreview(AppEnv.avatarsBucket, fileId, width: 160, quality: 70);

  bool isReady(LeaderboardWindow window) {
    if (_cached == null || _cachedAt == null) return false;
    if (DateTime.now().difference(_cachedAt!) > _ttl) return false;
    return _ready.contains(window);
  }

  LeaderboardSnapshot? peek({bool allowStale = false}) {
    if (_cached == null) return null;
    if (!allowStale &&
        _cachedAt != null &&
        DateTime.now().difference(_cachedAt!) > _ttl) {
      return null;
    }
    return _cached;
  }

  Future<void> prefetch() async {
    try {
      await load(window: LeaderboardWindow.daily);
    } catch (_) {
      return;
    }
    unawaited(_softLoad(LeaderboardWindow.weekly));
    unawaited(_softLoad(LeaderboardWindow.monthly));
  }

  Future<void> _softLoad(LeaderboardWindow window) async {
    try {
      await load(window: window);
    } catch (_) {}
  }

  Future<LeaderboardSnapshot> load({
    bool force = false,
    LeaderboardWindow window = LeaderboardWindow.daily,
  }) async {
    if (!force && isReady(window)) return _cached!;
    final pending = _inflight[window];
    if (pending != null) return pending;

    final future = _fetch(window);
    _inflight[window] = future;
    try {
      return await future;
    } finally {
      _inflight.remove(window);
    }
  }

  Future<LeaderboardSnapshot> _fetch(LeaderboardWindow window) async {
    Future<Map<String, dynamic>> once() async {
      final res = await _svc.functions.createExecution(
        functionId: AppEnv.fnLeaderboard,
        body: jsonEncode({'action': 'top', 'window': window.name}),
        xasync: false,
      );
      final raw = res.responseBody.trim();
      if (raw.isEmpty) throw Exception('empty leaderboard response');
      final data = jsonDecode(raw);
      if (data is! Map) throw Exception('Invalid leaderboard response.');
      final j = Map<String, dynamic>.from(data);
      if (j['ok'] != true) {
        throw Exception((j['error'] ?? 'Could not load ranks.').toString());
      }
      return j;
    }

    Map<String, dynamic> j;
    try {
      j = await once();
    } catch (_) {
      await Future<void>.delayed(const Duration(milliseconds: 350));
      j = await once();
    }

    List<LeaderboardEntry> list(dynamic board, String key) {
      final map = board is Map ? Map<String, dynamic>.from(board) : const {};
      final rows = (map[key] as List?) ?? const [];
      return rows
          .whereType<Map>()
          .map((e) => LeaderboardEntry.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    LeaderboardEntry meRow(dynamic slot, String key) {
      final map = slot is Map ? Map<String, dynamic>.from(slot) : const {};
      final row = map[key];
      if (row is Map) {
        return LeaderboardEntry.fromJson(Map<String, dynamic>.from(row));
      }
      return const LeaderboardEntry(
        rank: 0,
        userId: '',
        displayName: 'You',
        avatarFileId: '',
        coins: 0,
      );
    }

    final boards = j['boards'] as Map? ?? const {};
    final me = j['me'] as Map? ?? const {};
    final incoming = LeaderboardSnapshot(
      generatedAt: DateTime.tryParse('${j['generatedAt'] ?? ''}') ?? DateTime.now(),
      dailyReceived: list(boards['daily'], 'received'),
      weeklyReceived: list(boards['weekly'], 'received'),
      monthlyReceived: list(boards['monthly'], 'received'),
      lifetimeReceived: list(boards['lifetime'], 'received'),
      dailyMe: LeaderboardMe(received: meRow(me['daily'], 'received')),
      weeklyMe: LeaderboardMe(received: meRow(me['weekly'], 'received')),
      monthlyMe: LeaderboardMe(received: meRow(me['monthly'], 'received')),
      lifetimeMe: LeaderboardMe(received: meRow(me['lifetime'], 'received')),
    );

    final filled = <LeaderboardWindow>{};
    for (final raw in (j['windows'] as List?) ?? const []) {
      final name = raw.toString();
      for (final w in LeaderboardWindow.values) {
        if (w.name == name) filled.add(w);
      }
    }
    if (filled.isEmpty) filled.add(window);

    final snap = _cached == null ? incoming : _cached!.merge(incoming, filled);
    _cached = snap;
    _cachedAt = DateTime.now();
    _ready.addAll(filled);
    return snap;
  }
}

String compactCoins(int n) {
  if (n >= 10000000) return '${(n / 1000000).toStringAsFixed(0)}M';
  if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
  if (n >= 10000) return '${(n / 1000).toStringAsFixed(0)}K';
  if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
  return '$n';
}
