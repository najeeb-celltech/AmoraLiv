import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';

class CallHistoryItem {
  final String id;
  final String callerId;
  final String calleeId;
  final String otherAuthId;
  final bool isOutgoing;
  final String kind; // audio | video
  final String status; // ringing | active | ended | missed | rejected
  final int durationSec;
  final int coinsCharged;
  final DateTime createdAt;
  CallHistoryItem({
    required this.id,
    required this.callerId,
    required this.calleeId,
    required this.otherAuthId,
    required this.isOutgoing,
    required this.kind,
    required this.status,
    required this.durationSec,
    required this.coinsCharged,
    required this.createdAt,
  });
}

class StartCallResult {
  final String callId;
  final String roomId;
  final String kind;
  final String token;
  final int zegoAppId;
  final String zegoUserId;
  StartCallResult({
    required this.callId,
    required this.roomId,
    required this.kind,
    required this.token,
    required this.zegoAppId,
    required this.zegoUserId,
  });
}

/// Credentials from zego-token — callee must use the same [appId] + [userId]
/// the token was minted for, or ZEGO never peers and the timer never starts.
class ZegoRoomCredentials {
  final String token;
  final int appId;
  final String userId;
  ZegoRoomCredentials({
    required this.token,
    required this.appId,
    required this.userId,
  });
}

int _asInt(dynamic v) {
  if (v is int) return v;
  return int.tryParse('$v') ?? 0;
}

/// Must match server-side sanitizer in zego-token / call-session.
String sanitizeZegoUserId(String raw) {
  final safe = raw.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '');
  return safe.isEmpty ? 'anon' : safe;
}

class CallsRepository {
  CallsRepository(this._svc);
  final AppwriteService _svc;

  Future<StartCallResult> startCall({required String calleeAuthId, required String kind}) async {
    if (!AppEnv.enablePrivateCalls) {
      throw Exception('Calling is not available.');
    }
    final startRes = await _svc.functions.createExecution(
      functionId: AppEnv.fnCallSession,
      body: jsonEncode({'action': 'start', 'calleeAuthId': calleeAuthId, 'kind': kind}),
      xasync: false,
    );
    final startJson = jsonDecode(startRes.responseBody) as Map<String, dynamic>;
    if (startJson['ok'] != true) throw Exception(startJson['error'] ?? 'call start failed');

    final roomId = startJson['roomId'] as String;
    // Prefer the token minted by call-session (one round-trip). Fall back to
    // a separate zego-token call for older deployments.
    String? token = startJson['token'] as String?;
    var zegoAppId = _asInt(startJson['appId']);
    var zegoUserId = (startJson['userId'] as String?)?.trim() ?? '';

    if (token == null || token.isEmpty || zegoAppId == 0) {
      final creds = await tokenForRoom(roomId: roomId, kind: kind);
      token = creds.token;
      zegoAppId = creds.appId;
      zegoUserId = creds.userId;
    } else if (zegoUserId.isEmpty) {
      final me = await _svc.account.get();
      zegoUserId = sanitizeZegoUserId(me.$id);
    } else {
      zegoUserId = sanitizeZegoUserId(zegoUserId);
    }

    if (zegoAppId == 0) {
      zegoAppId = AppEnv.zegoAppId;
    }
    if (zegoAppId == 0) {
      throw Exception('ZEGO appId missing. Rebuild the app with ZEGO_APP_ID.');
    }

    return StartCallResult(
      callId: startJson['callId'] as String,
      roomId: roomId,
      kind: kind,
      token: token,
      zegoAppId: zegoAppId,
      zegoUserId: zegoUserId,
    );
  }

  Future<ZegoRoomCredentials> tokenForRoom({
    required String roomId,
    required String kind,
  }) async {
    final res = await _svc.functions.createExecution(
      functionId: AppEnv.fnZegoToken,
      body: jsonEncode({'roomId': roomId, 'kind': kind}),
      xasync: false,
    );
    final j = jsonDecode(res.responseBody) as Map<String, dynamic>;
    if (j['ok'] != true) throw Exception(j['error'] ?? 'zego token failed');
    final token = j['token'] as String? ?? '';
    var appId = _asInt(j['appId']);
    if (appId == 0) appId = AppEnv.zegoAppId;
    var userId = (j['userId'] as String?)?.trim() ?? '';
    if (userId.isEmpty) {
      final me = await _svc.account.get();
      userId = me.$id;
    }
    userId = sanitizeZegoUserId(userId);
    if (token.isEmpty || appId == 0) {
      throw Exception('Invalid ZEGO credentials from server');
    }
    return ZegoRoomCredentials(token: token, appId: appId, userId: userId);
  }

  Future<void> acceptCall(String callId) async {
    final res = await _svc.functions.createExecution(
      functionId: AppEnv.fnCallSession,
      body: jsonEncode({'action': 'accept', 'callId': callId}),
      xasync: false,
    );
    final j = jsonDecode(res.responseBody) as Map<String, dynamic>;
    if (j['ok'] != true) throw Exception(j['error'] ?? 'accept failed');
  }

  /// Recover room/kind when CallKit Accept arrives with a sparse payload.
  Future<({String roomId, String kind, String status})?> getCall(String callId) async {
    if (callId.isEmpty) return null;
    try {
      final doc = await _svc.databases.getDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.callsCollection,
        documentId: callId,
      );
      return (
        roomId: (doc.data['zegoRoomId'] as String?) ?? '',
        kind: (doc.data['kind'] as String?) ?? 'audio',
        status: (doc.data['status'] as String?) ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  /// Returns true if the call can continue, false if insufficient_coins and it was ended.
  Future<bool> heartbeat(String callId) async {
    final res = await _svc.functions.createExecution(
      functionId: AppEnv.fnCallSession,
      body: jsonEncode({'action': 'heartbeat', 'callId': callId}),
      xasync: false,
    );
    final j = jsonDecode(res.responseBody) as Map<String, dynamic>;
    if (j['ok'] == true) return true;
    if (j['ended'] == true) return false;
    throw Exception(j['error'] ?? 'heartbeat failed');
  }

  Future<void> stopCall(String callId, {String? endReason}) async {
    await _svc.functions.createExecution(
      functionId: AppEnv.fnCallSession,
      body: jsonEncode({'action': 'stop', 'callId': callId, 'endReason': endReason}),
      xasync: true,
    );
  }

  Future<List<CallHistoryItem>> loadHistory({int limit = 50}) async {
    final me = (await _svc.account.get()).$id;
    final outgoing = await _svc.databases.listDocuments(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.callsCollection,
      queries: [Query.equal('callerId', me), Query.orderDesc('\$createdAt'), Query.limit(limit)],
    );
    final incoming = await _svc.databases.listDocuments(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.callsCollection,
      queries: [Query.equal('calleeId', me), Query.orderDesc('\$createdAt'), Query.limit(limit)],
    );
    final combined = [...outgoing.documents, ...incoming.documents];
    final seen = <String>{};
    final items = <CallHistoryItem>[];
    for (final d in combined) {
      if (!seen.add(d.$id)) continue;
      final callerId = d.data['callerId'] as String;
      final calleeId = d.data['calleeId'] as String;
      final isOutgoing = callerId == me;
      items.add(CallHistoryItem(
        id: d.$id,
        callerId: callerId,
        calleeId: calleeId,
        otherAuthId: isOutgoing ? calleeId : callerId,
        isOutgoing: isOutgoing,
        kind: (d.data['kind'] as String?) ?? 'audio',
        status: (d.data['status'] as String?) ?? 'ended',
        durationSec: (d.data['durationSec'] as int?) ?? 0,
        coinsCharged: (d.data['coinsCharged'] as int?) ?? 0,
        createdAt: DateTime.tryParse(d.$createdAt) ?? DateTime.now(),
      ));
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items.take(limit).toList();
  }
}
