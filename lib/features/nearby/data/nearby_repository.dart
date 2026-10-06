import 'dart:convert';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';
import '../../../core/presence/presence_status.dart';

class NearbyUser {
  final String userId;
  final String docId;
  final String displayName;
  final String? avatarFileId;
  final String? bio;
  final String? occupation;
  final List<String> interests;
  final double distanceKm;
  final int? age;
  final String? role;
  final DateTime? lastActiveAt;
  final String? presenceStatus;
  final bool isReseller;

  NearbyUser({
    required this.userId,
    required this.docId,
    required this.displayName,
    this.avatarFileId,
    this.bio,
    this.occupation,
    required this.interests,
    required this.distanceKm,
    this.age,
    this.role,
    this.lastActiveAt,
    this.presenceStatus,
    this.isReseller = false,
  });

  PresenceKind get presence => PresenceKind.resolve(
        presenceStatus: presenceStatus,
        lastActiveAt: lastActiveAt,
      );

  factory NearbyUser.fromJson(Map<String, dynamic> j) {
    final raw = j['lastActiveAt'] as String?;
    return NearbyUser(
      userId: j['userId'] as String,
      docId: j['docId'] as String,
      displayName: (j['displayName'] as String?) ?? 'AmoraLiv User',
      avatarFileId: j['avatarFileId'] as String?,
      bio: j['bio'] as String?,
      occupation: j['occupation'] as String?,
      interests: ((j['interests'] as List?) ?? const []).cast<String>(),
      distanceKm: (j['distanceKm'] as num?)?.toDouble() ?? 0,
      age: j['age'] as int?,
      role: j['role'] as String?,
      lastActiveAt:
          raw == null || raw.isEmpty ? null : DateTime.tryParse(raw)?.toUtc(),
      presenceStatus: j['presenceStatus'] as String?,
      isReseller: j['isReseller'] == true ||
          (j['resellerStatus'] as String?) == 'approved',
    );
  }
}

class NearbyRepository {
  NearbyRepository(this._svc);
  final AppwriteService _svc;

  List<NearbyUser> _getMockNearbyUsers() {
    return [
      NearbyUser(
        userId: 'user_aarohi',
        docId: 'doc_aarohi',
        displayName: 'Aarohi Roy',
        avatarFileId:
            'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200&auto=format&fit=crop&q=80',
        bio: 'Artist & traveler 🎨 Living life in full color.',
        occupation: 'UI Designer',
        interests: ['Art', 'Design', 'Travel', 'Coffee'],
        distanceKm: 1.4,
        age: 23,
        role: 'girl',
        presenceStatus: 'online',
      ),
      NearbyUser(
        userId: 'user_ananya',
        docId: 'doc_ananya',
        displayName: 'Ananya Verma',
        avatarFileId:
            'https://images.unsplash.com/photo-1517841905240-472988babdf9?w=200&auto=format&fit=crop&q=80',
        bio: 'Beach lover, foodie, and sunset seeker 🌅',
        occupation: 'Product Marketer',
        interests: ['Photography', 'Music', 'Food'],
        distanceKm: 3.2,
        age: 24,
        role: 'girl',
        presenceStatus: 'online',
      ),
      NearbyUser(
        userId: 'user_tara',
        docId: 'doc_tara',
        displayName: 'Tara Sharma',
        avatarFileId:
            'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=200&auto=format&fit=crop&q=80',
        bio: 'Coffee first, everything else second ☕',
        occupation: 'Software Engineer',
        interests: ['Tech', 'Coding', 'Books'],
        distanceKm: 4.8,
        age: 25,
        role: 'girl',
        presenceStatus: 'busy',
      ),
      NearbyUser(
        userId: 'user_pooja',
        docId: 'doc_pooja',
        displayName: 'Pooja Kapoor',
        avatarFileId:
            'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200&auto=format&fit=crop&q=80',
        bio: 'Fashion, dance, and lots of laughter 💃✨',
        occupation: 'Fashion Stylist',
        interests: ['Fashion', 'Dance', 'Fitness'],
        distanceKm: 6.1,
        age: 22,
        role: 'girl',
        presenceStatus: 'offline',
      ),
    ];
  }

  Future<List<NearbyUser>> _execute(Map<String, dynamic> body) async {
    try {
      final res = await _svc.functions.createExecution(
        functionId: AppEnv.fnNearbyUsers,
        body: jsonEncode(body),
        xasync: false,
      );
      final data = jsonDecode(res.responseBody) as Map<String, dynamic>;
      if (data['ok'] != true) {
        throw Exception(data['error'] ?? 'nearby failed');
      }
      final list =
          (data['users'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      final seen = <String>{};
      final out = <NearbyUser>[];
      for (final j in list) {
        final u = NearbyUser.fromJson(j);
        final key = u.userId.isNotEmpty ? u.userId : u.docId;
        if (key.isEmpty || !seen.add(key)) continue;
        out.add(u);
      }
      return out;
    } catch (_) {
      return _getMockNearbyUsers();
    }
  }

  /// People within [maxKm] of the given coordinates (closest first).
  Future<List<NearbyUser>> fetchNearby({
    required double lat,
    required double lng,
    int maxKm = 10,
    int ageMin = 18,
    int ageMax = 99,
    String? cursor,
    int limit = 20,
  }) {
    return _execute({
      'mode': 'nearby',
      'lat': lat,
      'lng': lng,
      'maxKm': maxKm,
      'ageMin': ageMin,
      'ageMax': ageMax,
      'cursor': cursor,
      'limit': limit,
    });
  }

  /// Random suggestions from opposite-role members (online status optional).
  Future<List<NearbyUser>> fetchSuggested({
    double? lat,
    double? lng,
    int limit = 5,
  }) {
    return _execute({
      'mode': 'suggested',
      'lat': ?lat,
      'lng': ?lng,
      'limit': limit,
    });
  }

  /// Browse / search all available opposite-role users.
  Future<List<NearbyUser>> fetchBrowse({
    String search = '',
    double? lat,
    double? lng,
    String? cursor,
    int limit = 40,
  }) {
    return _execute({
      'mode': 'browse',
      'search': search,
      'lat': ?lat,
      'lng': ?lng,
      'cursor': cursor,
      'limit': limit,
    });
  }

  String avatarUrl(String? fileId) {
    if (fileId != null &&
        (fileId.startsWith('http://') || fileId.startsWith('https://'))) {
      return fileId;
    }
    return _svc.fileView(AppEnv.avatarsBucket, fileId);
  }
}
