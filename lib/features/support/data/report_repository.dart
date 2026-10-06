import 'package:appwrite/appwrite.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';

typedef ReportProgress = void Function(double progress, String label);

class ReportRepository {
  ReportRepository(this._svc);
  final AppwriteService _svc;

  Future<List<String>> uploadAttachments(
    List<String> paths, {
    ReportProgress? onProgress,
  }) async {
    final me = await _svc.account.get();
    final ids = <String>[];
    final total = paths.length.clamp(0, 8);
    for (var i = 0; i < total; i++) {
      final path = paths[i];
      onProgress?.call(
        0.08 + (0.72 * i / total),
        'Uploading screenshot ${i + 1} of $total…',
      );
      final lower = path.toLowerCase();
      final ext = lower.endsWith('.webp')
          ? 'webp'
          : lower.endsWith('.png')
              ? 'png'
              : lower.endsWith('.jpeg')
                  ? 'jpeg'
                  : 'jpg';
      try {
        final file = await _svc.storage.createFile(
          bucketId: AppEnv.reportAttachmentsBucket,
          fileId: ID.unique(),
          file: InputFile.fromPath(
            path: path,
            filename: 'report_${me.$id}_$i.$ext',
          ),
          permissions: [
            Permission.read(Role.user(me.$id)),
            Permission.update(Role.user(me.$id)),
            Permission.delete(Role.user(me.$id)),
            // Admins must be able to open screenshots in the control center.
            Permission.read(Role.team('admins')),
          ],
        );
        ids.add(file.$id);
      } on AppwriteException catch (e) {
        // Some clients reject Role.team — retry with user-only perms.
        if ((e.message ?? '').toLowerCase().contains('role') ||
            (e.message ?? '').toLowerCase().contains('permission')) {
          try {
            final file = await _svc.storage.createFile(
              bucketId: AppEnv.reportAttachmentsBucket,
              fileId: ID.unique(),
              file: InputFile.fromPath(
                path: path,
                filename: 'report_${me.$id}_$i.$ext',
              ),
              permissions: [
                Permission.read(Role.user(me.$id)),
                Permission.update(Role.user(me.$id)),
                Permission.delete(Role.user(me.$id)),
              ],
            );
            ids.add(file.$id);
            continue;
          } on AppwriteException catch (e2) {
            throw Exception(
              e2.message?.trim().isNotEmpty == true
                  ? e2.message!
                  : 'Could not upload screenshot ${i + 1}. Check photo permissions and try again.',
            );
          }
        }
        throw Exception(
          e.message?.trim().isNotEmpty == true
              ? e.message!
              : 'Could not upload screenshot ${i + 1}. Check photo permissions and try again.',
        );
      }
    }
    return ids;
  }

  Future<String> _createReportDoc({
    required Map<String, dynamic> data,
    required String reporterId,
    ReportProgress? onProgress,
  }) async {
    onProgress?.call(0.88, 'Submitting report…');
    try {
      final doc = await _svc.databases.createDocument(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.reportsCollection,
        documentId: ID.unique(),
        data: data,
        permissions: [
          Permission.read(Role.user(reporterId)),
          Permission.read(Role.team('admins')),
          Permission.update(Role.team('admins')),
        ],
      );
      onProgress?.call(1.0, 'Submitted');
      return doc.$id;
    } on AppwriteException catch (e) {
      if ((e.message ?? '').toLowerCase().contains('permission') ||
          (e.message ?? '').toLowerCase().contains('role')) {
        try {
          final doc = await _svc.databases.createDocument(
            databaseId: AppEnv.databaseId,
            collectionId: AppEnv.reportsCollection,
            documentId: ID.unique(),
            data: data,
            permissions: [
              Permission.read(Role.user(reporterId)),
            ],
          );
          onProgress?.call(1.0, 'Submitted');
          return doc.$id;
        } on AppwriteException catch (e2) {
          throw Exception(
            e2.message?.trim().isNotEmpty == true
                ? e2.message!
                : 'Could not submit report. Please try again.',
          );
        }
      }
      throw Exception(
        e.message?.trim().isNotEmpty == true
            ? e.message!
            : 'Could not submit report. Please try again.',
      );
    }
  }

  /// Creates the report document directly (collection allows `create("users")`).
  Future<String> submitProblemWithFiles({
    required String title,
    required String details,
    List<String> filePaths = const [],
    ReportProgress? onProgress,
  }) async {
    final cleanTitle = title.trim();
    final cleanDetails = details.trim();
    if (cleanTitle.length < 3) {
      throw Exception('Add a short title for the problem.');
    }
    if (cleanDetails.length < 10) {
      throw Exception('Please describe the problem in more detail.');
    }

    onProgress?.call(0.04, 'Preparing report…');

    final me = await _svc.account.get();
    final ids = filePaths.isEmpty
        ? <String>[]
        : await uploadAttachments(filePaths, onProgress: onProgress);

    final reason = '$cleanTitle: $cleanDetails';
    final data = <String, dynamic>{
      'reporterId': me.$id,
      'targetUserId': '',
      'targetType': 'app',
      'targetId': 'app',
      'reason': reason.length > 500 ? reason.substring(0, 500) : reason,
      'title': cleanTitle.length > 120 ? cleanTitle.substring(0, 120) : cleanTitle,
      'details':
          cleanDetails.length > 2000 ? cleanDetails.substring(0, 2000) : cleanDetails,
      'category': 'problem',
      'status': 'open',
    };
    if (ids.isNotEmpty) {
      data['attachmentIds'] = ids;
    }

    return _createReportDoc(
      data: data,
      reporterId: me.$id,
      onProgress: onProgress,
    );
  }

  /// Report another user from their profile (details + optional screenshots).
  Future<String> submitUserReportWithFiles({
    required String targetAuthId,
    required String title,
    required String details,
    List<String> filePaths = const [],
    ReportProgress? onProgress,
  }) async {
    final cleanTarget = targetAuthId.trim();
    final cleanTitle = title.trim();
    final cleanDetails = details.trim();
    if (cleanTarget.isEmpty) {
      throw Exception('Missing user to report.');
    }
    if (cleanTitle.length < 3) {
      throw Exception('Add a short title for the report.');
    }
    if (cleanDetails.length < 10) {
      throw Exception('Please describe what happened in more detail.');
    }

    onProgress?.call(0.04, 'Preparing report…');

    final me = await _svc.account.get();
    if (me.$id == cleanTarget) {
      throw Exception('You cannot report yourself.');
    }

    final ids = filePaths.isEmpty
        ? <String>[]
        : await uploadAttachments(filePaths, onProgress: onProgress);

    final reason = '$cleanTitle: $cleanDetails';
    final data = <String, dynamic>{
      'reporterId': me.$id,
      'targetUserId': cleanTarget,
      'targetType': 'user',
      'targetId': cleanTarget,
      'reason': reason.length > 500 ? reason.substring(0, 500) : reason,
      'title': cleanTitle.length > 120 ? cleanTitle.substring(0, 120) : cleanTitle,
      'details':
          cleanDetails.length > 2000 ? cleanDetails.substring(0, 2000) : cleanDetails,
      'category': 'user',
      'status': 'open',
    };
    if (ids.isNotEmpty) {
      data['attachmentIds'] = ids;
    }

    return _createReportDoc(
      data: data,
      reporterId: me.$id,
      onProgress: onProgress,
    );
  }
}
