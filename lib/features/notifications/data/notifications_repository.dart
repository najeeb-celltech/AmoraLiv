import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';

class VoxNotification {
  final String id;
  final String type;
  final String title;
  final String? body;
  final DateTime createdAt;
  final DateTime? readAt;
  final String actorId;
  final String actorName;
  final String actorAvatarFileId;
  final String actorAvatarUrl;
  /// Deep-link payload from the notification `data` JSON field.
  final String postId;
  final String threadId;
  final String senderId;
  final String commentId;
  final Map<String, dynamic> data;

  VoxNotification({
    required this.id,
    required this.type,
    required this.title,
    this.body,
    required this.createdAt,
    this.readAt,
    this.actorId = '',
    this.actorName = '',
    this.actorAvatarFileId = '',
    this.actorAvatarUrl = '',
    this.postId = '',
    this.threadId = '',
    this.senderId = '',
    this.commentId = '',
    this.data = const {},
  });

  bool get isSocial =>
      type == 'new_like' || type == 'new_comment' || type == 'new_follow';

  bool get opensPost =>
      (type == 'new_like' || type == 'new_comment') && postId.isNotEmpty;

  bool get opensChat =>
      type == 'new_message' && (senderId.isNotEmpty || threadId.isNotEmpty);

  bool get opensProfile => type == 'new_follow' && actorId.isNotEmpty;

  bool get opensLive {
    if (type != 'live_invite') return false;
    return ((data['roomId'] as String?) ?? '').isNotEmpty;
  }
}

class NotificationsRepository {
  NotificationsRepository(this._svc);
  final AppwriteService _svc;

  String avatarUrl(String? fileId) =>
      _svc.filePreview(AppEnv.avatarsBucket, fileId, width: 160, quality: 70);

  Future<List<VoxNotification>> list({int limit = 12, String? cursor}) async {
    final me = await _svc.account.get();
    final queries = <String>[
      Query.equal('userId', me.$id),
      Query.orderDesc('\$createdAt'),
      Query.limit(limit + 4),
    ];
    if (cursor != null && cursor.isNotEmpty) {
      queries.add(Query.cursorAfter(cursor));
    }
    final res = await _svc.databases.listDocuments(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.notificationsCollection,
      queries: queries,
    );

    // Chat messages stay in Chat/History — hide from the in-app inbox.
    const inboxHidden = {'new_message'};

    final parsed = res.documents
        .where((d) => !inboxHidden.contains(d.data['type'] as String? ?? ''))
        .map((d) {
      final data = _parseData(d.data['data']);
      final actorId = (data['actorId'] as String?) ??
          (data['senderId'] as String?) ??
          '';
      return (
        id: d.$id,
        type: d.data['type'] as String? ?? '',
        title: d.data['title'] as String? ?? '',
        body: d.data['body'] as String?,
        createdAt: DateTime.tryParse(d.$createdAt) ?? DateTime.now(),
        readAt: d.data['readAt'] != null
            ? DateTime.tryParse(d.data['readAt'] as String)
            : null,
        actorId: actorId,
        actorName: (data['actorName'] as String?) ??
            (data['senderName'] as String?) ??
            '',
        actorAvatarFileId: (data['actorAvatarFileId'] as String?) ?? '',
        postId: (data['postId'] as String?) ?? '',
        threadId: (data['threadId'] as String?) ?? '',
        senderId: (data['senderId'] as String?) ?? '',
        commentId: (data['commentId'] as String?) ?? '',
        data: data,
      );
    }).toList();

    // Backfill avatars for older notifications that only have actorId.
    final needLookup = parsed
        .where((n) =>
            n.actorId.isNotEmpty &&
            n.actorAvatarFileId.isEmpty &&
            (n.type == 'new_like' ||
                n.type == 'new_comment' ||
                n.type == 'new_follow' ||
                n.type == 'new_message'))
        .map((n) => n.actorId)
        .toSet();

    final avatars = <String, ({String name, String fileId})>{};
    for (final authId in needLookup) {
      try {
        final u = await _svc.databases.listDocuments(
          databaseId: AppEnv.databaseId,
          collectionId: AppEnv.usersCollection,
          queries: [Query.equal('authId', authId), Query.limit(1)],
        );
        if (u.documents.isEmpty) continue;
        final doc = u.documents.first;
        avatars[authId] = (
          name: (doc.data['displayName'] as String?) ?? 'Someone',
          fileId: (doc.data['avatarFileId'] as String?) ?? '',
        );
      } catch (_) {}
    }

    return parsed.map((n) {
      final lookup = avatars[n.actorId];
      final fileId = n.actorAvatarFileId.isNotEmpty
          ? n.actorAvatarFileId
          : (lookup?.fileId ?? '');
      final name = n.actorName.isNotEmpty
          ? n.actorName
          : (lookup?.name ?? '');
      return VoxNotification(
        id: n.id,
        type: n.type,
        title: n.title,
        body: n.body,
        createdAt: n.createdAt,
        readAt: n.readAt,
        actorId: n.actorId,
        actorName: name,
        actorAvatarFileId: fileId,
        actorAvatarUrl: fileId.isEmpty ? '' : avatarUrl(fileId),
        postId: n.postId,
        threadId: n.threadId,
        senderId: n.senderId,
        commentId: n.commentId,
        data: n.data,
      );
    }).take(limit).toList();
  }

  Map<String, dynamic> _parseData(dynamic raw) {
    if (raw == null) return {};
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return {};
  }

  Future<void> markRead(String id) async {
    await _svc.databases.updateDocument(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.notificationsCollection,
      documentId: id,
      data: {'readAt': DateTime.now().toUtc().toIso8601String()},
    );
  }
}
