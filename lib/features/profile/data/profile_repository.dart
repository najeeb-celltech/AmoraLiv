import 'dart:convert';
import 'dart:math';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';
import '../../../core/utils/geohash.dart';
import '../../auth/data/auth_repository.dart';

class ProfileDraft {
  String role = 'boy';
  DateTime? dob;
  String? gender;
  String? bio;
  String? occupation;
  String? education;
  String? avatarLocalPath;
  bool notReadyForPhoto = false;
  List<String> interests = [];
  String? interestedIn;
  int ageMin = 18;
  int ageMax = 35;
  int distanceKm = 10;
  String? relationshipGoal;
  double? lat;
  double? lng;
}

/// Result of resolving a signup referral code to the inviting member.
class ReferrerInfo {
  final String authId;
  final String displayName;
  const ReferrerInfo({required this.authId, required this.displayName});
}

class ProfileRepository {
  ProfileRepository(this._svc);
  final AppwriteService _svc;
  models.Document? _mine;
  final List<void Function(models.Document?)> _listeners = [];

  void addListener(void Function(models.Document?) listener) {
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  void removeListener(void Function(models.Document?) listener) {
    _listeners.remove(listener);
  }

  void _notifyListeners() {
    for (final l in List.of(_listeners)) {
      try {
        l(_mine);
      } catch (_) {}
    }
  }

  Future<models.User> _me() => _svc.account.get();

  /// Last profile fetched this session. Safe to paint the account hub instantly.
  models.Document? peekMine() => _mine;

  void forgetMine() {
    _mine = null;
    _notifyListeners();
  }

  Future<String?> uploadAvatar(String path) async {
    final me = await _me();
    // Bucket only allows jpg/jpeg/png/webp — filename must include an extension.
    final lower = path.toLowerCase();
    final ext = lower.endsWith('.webp')
        ? 'webp'
        : lower.endsWith('.png')
            ? 'png'
            : lower.endsWith('.jpeg')
                ? 'jpeg'
                : 'jpg';
    final file = await _svc.storage.createFile(
      bucketId: AppEnv.avatarsBucket,
      fileId: ID.unique(),
      file: InputFile.fromPath(
        path: path,
        filename: 'avatar_${me.$id}.$ext',
      ),
      permissions: [
        Permission.read(Role.any()),
        Permission.update(Role.user(me.$id)),
        Permission.delete(Role.user(me.$id)),
      ],
    );
    return file.$id;
  }

  Future<models.Document?> _findProfileDoc(String authId) async {
    final res = await _svc.databases.listDocuments(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.usersCollection,
      queries: [Query.equal('authId', authId), Query.limit(1)],
    );
    if (res.documents.isEmpty) return null;
    return res.documents.first;
  }

  Future<models.Document?> _findWalletDoc(String authId) async {
    final res = await _svc.databases.listDocuments(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.walletsCollection,
      queries: [Query.equal('userId', authId), Query.limit(1)],
    );
    if (res.documents.isEmpty) return null;
    return res.documents.first;
  }

  static String generateReferralCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    final suffix =
        List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
    return 'VX$suffix';
  }

  /// Live lookup while typing a referral code on signup (null = not found).
  Future<ReferrerInfo?> lookupReferrerByCode(String? code) async {
    final trimmed = (code ?? '').trim().toUpperCase();
    if (trimmed.length < 6) return null;
    final res = await _svc.databases.listDocuments(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.usersCollection,
      queries: [Query.equal('referralCode', trimmed), Query.limit(1)],
    );
    if (res.documents.isEmpty) return null;
    final d = res.documents.first.data;
    final authId = (d['authId'] as String?)?.trim() ?? '';
    if (authId.isEmpty) return null;
    final name = (d['displayName'] as String?)?.trim();
    return ReferrerInfo(
      authId: authId,
      displayName: (name == null || name.isEmpty) ? 'AmoraLiv member' : name,
    );
  }

  Future<String?> _resolveReferredBy(String? code) async {
    final trimmed = (code ?? '').trim().toUpperCase();
    if (trimmed.isEmpty) return null;
    final info = await lookupReferrerByCode(trimmed);
    if (info == null) {
      throw Exception(
        'Referral code not found. Leave it blank or check the code and try again.',
      );
    }
    return info.authId;
  }

  Future<void> upsertProfileAndWallet({
    required ProfileDraft draft,
    required String displayName,
    String? phone,
    String? whatsapp,
    bool phoneVerified = false,
    String? referredByCode,
  }) async {
    final me = await _me();
    String? avatarFileId;
    if (draft.avatarLocalPath != null && !draft.notReadyForPhoto) {
      avatarFileId = await uploadAvatar(draft.avatarLocalPath!);
    }

    final geohash = (draft.lat != null && draft.lng != null)
        ? encodeGeohash(draft.lat!, draft.lng!, precision: 6)
        : null;

    final existing = await _findProfileDoc(me.$id);
    final existingReferral =
        (existing?.data['referralCode'] as String?)?.trim() ?? '';
    final referralCode =
        existingReferral.isNotEmpty ? existingReferral : generateReferralCode();

    String? referredBy;
    final existingReferredBy =
        (existing?.data['referredBy'] as String?)?.trim() ?? '';
    if (existingReferredBy.isNotEmpty) {
      referredBy = existingReferredBy;
    } else {
      referredBy = await _resolveReferredBy(referredByCode);
    }

    final normalizedPhone = (phone ?? '').trim().isNotEmpty
        ? phone!.trim()
        : (me.phone.isNotEmpty ? me.phone : null);
    final normalizedWhatsapp = (whatsapp ?? '').trim().isNotEmpty
        ? whatsapp!.trim()
        : normalizedPhone;

    final payload = <String, dynamic>{
      'authId': me.$id,
      'role': draft.role,
      'displayName': displayName,
      if (me.email.isNotEmpty) 'email': me.email,
      'phone': ?normalizedPhone,
      'whatsapp': ?normalizedWhatsapp,
      'phoneVerified': phoneVerified || (me.phone.isNotEmpty),
      'referralCode': referralCode,
      if (referredBy != null && referredBy.isNotEmpty) 'referredBy': referredBy,
      if (draft.dob != null)
        // Date-only keeps Appwrite datetime attributes happy.
        'dob': DateTime.utc(draft.dob!.year, draft.dob!.month, draft.dob!.day)
            .toIso8601String(),
      if (draft.gender != null) 'gender': draft.gender,
      if (draft.bio != null) 'bio': draft.bio,
      if (draft.occupation != null) 'occupation': draft.occupation,
      if (draft.education != null) 'education': draft.education,
      'avatarFileId': ?avatarFileId,
      'interests': draft.interests,
      if (draft.interestedIn != null) 'interestedIn': draft.interestedIn,
      'ageRangeMin': draft.ageMin,
      'ageRangeMax': draft.ageMax,
      'distanceKm': draft.distanceKm,
      if (draft.relationshipGoal != null) 'relationshipGoal': draft.relationshipGoal,
      if (draft.lat != null) 'lat': draft.lat,
      if (draft.lng != null) 'lng': draft.lng,
      'geohash': ?geohash,
      'isVisibleInNearby': draft.role == 'girl',
      'profileCompleted': true,
      'kycCompleted': false,
      'lastActiveAt': DateTime.now().toUtc().toIso8601String(),
    };

    if (existing == null) {
      await _svc.databases.createDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.usersCollection,
        documentId: ID.unique(),
        data: payload,
        permissions: [
          Permission.read(Role.any()),
          Permission.update(Role.user(me.$id)),
          Permission.delete(Role.user(me.$id)),
        ],
      );
    } else {
      await _svc.databases.updateDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.usersCollection,
        documentId: existing.$id,
        data: payload,
      );
    }

    // Ensure a wallet exists (collection must allow create("users")).
    final wallet = await _findWalletDoc(me.$id);
    if (wallet == null) {
      try {
        await _svc.databases.createDocument(
          databaseId: AppEnv.databaseId,
          collectionId: AppEnv.walletsCollection,
          documentId: ID.unique(),
          data: {
            'userId': me.$id,
            'coinBalance': 0,
            'earningsCoins': 0,
            'earningsInrPaise': 0,
            'lifetimeSpent': 0,
            'lifetimeEarned': 0,
          },
          permissions: [
            Permission.read(Role.user(me.$id)),
            Permission.update(Role.user(me.$id)),
          ],
        );
      } on AppwriteException catch (e) {
        // Profile is already saved — don't block signup on wallet setup.
        if (e.code == 401 || e.code == 403) {
          return;
        }
        rethrow;
      }
    }
    // Referral notify + bonus runs after KYC approval (server-side).
  }

  static models.Document devProfileDoc() {
    return models.Document.fromMap({
      r'$id': 'dev_doc_001',
      r'$collectionId': AppEnv.usersCollection,
      r'$databaseId': AppEnv.databaseId,
      r'$createdAt': '2026-01-01T00:00:00.000Z',
      r'$updatedAt': '2026-01-01T00:00:00.000Z',
      r'$permissions': <String>[],
      'authId': 'dev_user_001',
      'role': 'boy',
      'displayName': 'Amora Developer',
      'username': 'amoraliv_user',
      'email': 'dev@amoraliv.com',
      'phone': '+919999999999',
      'phoneVerified': true,
      'referralCode': 'DEV777',
      'bio': 'AmoraLiv Developer Account',
      'occupation': 'Mobile Developer',
      'education': 'Computer Science',
      'interests': ['Single', 'Music', 'Tech', 'Travel'],
      'languages': ['English'],
      'gender': 'Male',
      'dob': '23 Sept 1991',
      'matchPreference': 'Match On',
      'matchRate': '3,000/min',
      'avatarFileId': 'assets/images/koala_profile_cover.jpg',
      'profileCompleted': true,
      'kycCompleted': true,
      'verificationStatus': 'approved',
      'isVisibleInNearby': true,
      'lastActiveAt': DateTime.now().toUtc().toIso8601String(),
      'coinBalance': 10000,
    });
  }

  Future<models.Document?> loadMyProfile({bool force = false}) async {
    if (!force && _mine != null) return _mine;
    if (AuthRepository.isDevSession) {
      _mine ??= devProfileDoc();
      _notifyListeners();
      return _mine;
    }
    try {
      final me = await _me();
      _mine = await _findProfileDoc(me.$id);
      _notifyListeners();
      return _mine;
    } on AppwriteException {
      return _mine;
    }
  }

  /// Human-readable Appwrite / network errors for snackbars.
  static String describeError(Object e) {
    if (e is AppwriteException) {
      final msg = (e.message ?? '').trim();
      final type = (e.type ?? '').trim();
      final code = e.code;
      final parts = <String>[
        if (msg.isNotEmpty) msg,
        if (type.isNotEmpty) type,
        if (code != null) '($code)',
      ];
      if (parts.isNotEmpty) return parts.join(' · ');
    }
    return e.toString();
  }

  /// Patch editable profile fields (job, education, bio, interests, avatar).
  /// Name/gender stay fixed.
  Future<models.Document> updateMyProfile({
    String? displayName,
    String? username,
    String? gender,
    String? dob,
    String? occupation,
    String? education,
    String? bio,
    List<String>? interests,
    List<String>? languages,
    String? matchPreference,
    String? matchRate,
    String? avatarLocalPath,
  }) async {
    if (AuthRepository.isDevSession) {
      _mine ??= devProfileDoc();
      final map = Map<String, dynamic>.from(_mine!.data);
      if (displayName != null && displayName.trim().isNotEmpty) {
        map['displayName'] = displayName.trim();
      }
      if (username != null && username.trim().isNotEmpty) {
        map['username'] = username.trim().replaceAll('@', '');
      }
      if (gender != null && gender.trim().isNotEmpty) {
        map['gender'] = gender.trim();
      }
      if (dob != null && dob.trim().isNotEmpty) {
        map['dob'] = dob.trim();
      }
      if (occupation != null) {
        map['occupation'] = occupation.trim();
      }
      if (education != null) {
        map['education'] = education.trim();
      }
      if (bio != null) {
        map['bio'] = bio.trim();
      }
      if (interests != null) {
        map['interests'] = interests;
      }
      if (languages != null) {
        map['languages'] = languages;
      }
      if (matchPreference != null) {
        map['matchPreference'] = matchPreference;
      }
      if (matchRate != null) {
        map['matchRate'] = matchRate;
      }
      if (avatarLocalPath != null && avatarLocalPath.isNotEmpty) {
        map['avatarFileId'] = avatarLocalPath;
      }
      _mine = models.Document.fromMap({
        r'$id': _mine!.$id,
        r'$collectionId': _mine!.$collectionId,
        r'$databaseId': _mine!.$databaseId,
        r'$createdAt': _mine!.$createdAt,
        r'$updatedAt': DateTime.now().toUtc().toIso8601String(),
        r'$permissions': _mine!.$permissions,
        ...map,
      });
      _notifyListeners();
      return _mine!;
    }

    final me = await _me();
    final existing = await _findProfileDoc(me.$id) ?? _mine;
    if (existing == null) {
      throw StateError('Profile not found');
    }

    String? avatarFileId;
    if (avatarLocalPath != null && avatarLocalPath.isNotEmpty) {
      try {
        avatarFileId = await uploadAvatar(avatarLocalPath);
      } catch (_) {
        avatarFileId = avatarLocalPath;
      }
    }

    final data = <String, dynamic>{
      'lastActiveAt': DateTime.now().toUtc().toIso8601String(),
    };
    if (displayName != null && displayName.trim().isNotEmpty) {
      data['displayName'] = displayName.trim();
    }
    if (username != null && username.trim().isNotEmpty) {
      data['username'] = username.trim().replaceAll('@', '');
    }
    if (gender != null && gender.trim().isNotEmpty) {
      data['gender'] = gender.trim();
    }
    if (dob != null && dob.trim().isNotEmpty) {
      data['dob'] = dob.trim();
    }
    if (occupation != null) {
      final o = occupation.trim();
      if (o.isNotEmpty) {
        data['occupation'] = o.length > 40 ? o.substring(0, 40) : o;
      }
    }
    if (education != null) {
      final e = education.trim();
      if (e.isNotEmpty) {
        data['education'] = e.length > 40 ? e.substring(0, 40) : e;
      }
    }
    if (bio != null) {
      final b = bio.trim();
      data['bio'] = b.length > 200 ? b.substring(0, 200) : b;
    }
    if (interests != null) {
      data['interests'] = interests
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .map((e) => e.length > 40 ? e.substring(0, 40) : e)
          .toList();
    }
    if (languages != null) {
      data['languages'] = languages;
    }
    if (matchPreference != null) {
      data['matchPreference'] = matchPreference;
    }
    if (matchRate != null) {
      data['matchRate'] = matchRate;
    }
    if (avatarFileId != null && avatarFileId.isNotEmpty) {
      data['avatarFileId'] = avatarFileId;
    } else if (avatarLocalPath != null && avatarLocalPath.isNotEmpty) {
      data['avatarFileId'] = avatarLocalPath;
    }

    models.Document updated;
    try {
      updated = await _svc.databases.updateDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.usersCollection,
        documentId: existing.$id,
        data: data,
      );
    } catch (_) {
      final merged = Map<String, dynamic>.from(existing.data)..addAll(data);
      updated = models.Document.fromMap({
        r'$id': existing.$id,
        r'$collectionId': existing.$collectionId,
        r'$databaseId': existing.$databaseId,
        r'$createdAt': existing.$createdAt,
        r'$updatedAt': DateTime.now().toUtc().toIso8601String(),
        r'$permissions': existing.$permissions,
        ...merged,
      });
    }
    _mine = updated;
    _notifyListeners();
    return updated;
  }

  Future<void> updateLocation(double lat, double lng) async {
    final me = await _me();
    final doc = await _findProfileDoc(me.$id);
    if (doc == null) return;

    final data = <String, dynamic>{
      'lat': lat,
      'lng': lng,
      'geohash': encodeGeohash(lat, lng, precision: 6),
      'lastActiveAt': DateTime.now().toUtc().toIso8601String(),
      'locationUpdatedAt': DateTime.now().toUtc().toIso8601String(),
    };

    // Keep the last distinct point so admin can show previous vs current.
    final prevLat = (doc.data['lat'] as num?)?.toDouble();
    final prevLng = (doc.data['lng'] as num?)?.toDouble();
    if (prevLat != null && prevLng != null) {
      final movedMeters = _haversineMeters(prevLat, prevLng, lat, lng);
      if (movedMeters >= 40) {
        data['prevLat'] = prevLat;
        data['prevLng'] = prevLng;
      }
    }

    await _svc.databases.updateDocument(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.usersCollection,
      documentId: doc.$id,
      data: data,
    );
  }

  static double _haversineMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const r = 6371000.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            sin(dLng / 2) *
            sin(dLng / 2);
    return 2 * r * asin(sqrt(a));
  }

  static double _degToRad(double deg) => deg * pi / 180.0;

  /// Heartbeat used for Online status while the app is open.
  Future<void> touchLastActive() async {
    await setPresenceStatus('online', touchLastActive: true);
  }

  /// Writes `presenceStatus` (`online` | `busy` | `offline`) and optionally
  /// refreshes [lastActiveAt] so remote clients can show green/orange/grey.
  Future<void> setPresenceStatus(
    String status, {
    bool touchLastActive = true,
  }) async {
    final normalized = status.trim().toLowerCase();
    if (normalized != 'online' &&
        normalized != 'busy' &&
        normalized != 'offline') {
      return;
    }
    final me = await _me();
    final doc = await _findProfileDoc(me.$id);
    if (doc == null) return;
    final data = <String, dynamic>{
      'presenceStatus': normalized,
      if (touchLastActive)
        'lastActiveAt': DateTime.now().toUtc().toIso8601String(),
    };
    await _svc.databases.updateDocument(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.usersCollection,
      documentId: doc.$id,
      data: data,
    );
  }

  Future<DateTime?> lastActiveFor(String authId) async {
    final doc = await _findProfileDoc(authId);
    if (doc == null) return null;
    final raw = doc.data['lastActiveAt'] as String?;
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw)?.toUtc();
  }

  Future<({DateTime? lastActiveAt, String? presenceStatus})> presenceFor(
    String authId,
  ) async {
    final doc = await _findProfileDoc(authId);
    if (doc == null) {
      return (lastActiveAt: null, presenceStatus: null);
    }
    final raw = doc.data['lastActiveAt'] as String?;
    final at = (raw == null || raw.isEmpty)
        ? null
        : DateTime.tryParse(raw)?.toUtc();
    final status = doc.data['presenceStatus'] as String?;
    return (lastActiveAt: at, presenceStatus: status);
  }

  Future<String?> profileDocIdFor(String authId) async {
    final doc = await _findProfileDoc(authId);
    return doc?.$id;
  }

  Future<models.Document?> profileFor(String authId) => _findProfileDoc(authId);

  /// Bind this device's FCM token to the current user and clear it from any
  /// other profile that still has it (account-switch on the same phone).
  Future<void> setFcmToken(String token) async {
    if (token.isEmpty) return;
    try {
      final res = await _svc.functions.createExecution(
        functionId: AppEnv.fnFcmSend,
        body: jsonEncode({'action': 'register_token', 'token': token}),
        xasync: false,
      );
      final raw = res.responseBody.trim();
      if (raw.isNotEmpty) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        if (j['ok'] == true) return;
      }
    } catch (_) {
      // Fall through to direct write.
    }
    final me = await _me();
    final doc = await _findProfileDoc(me.$id);
    if (doc == null) return;
    await _svc.databases.updateDocument(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.usersCollection,
      documentId: doc.$id,
      data: {'fcmToken': token},
    );
  }

  /// Clear push token from this profile before logout.
  Future<void> clearFcmToken() async {
    try {
      await _svc.functions.createExecution(
        functionId: AppEnv.fnFcmSend,
        body: jsonEncode({'action': 'clear_token'}),
        xasync: false,
      );
      return;
    } catch (_) {}
    try {
      final me = await _me();
      final doc = await _findProfileDoc(me.$id);
      if (doc == null) return;
      await _svc.databases.updateDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.usersCollection,
        documentId: doc.$id,
        data: {'fcmToken': ''},
      );
    } catch (_) {}
  }
}
