import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';

class KycExtractResult {
  final String aadhaarNumber;
  final String panNumber;
  final String fullName;
  final String currentAddress;
  final String? warning;
  final bool aadhaarMatched;

  const KycExtractResult({
    this.aadhaarNumber = '',
    this.panNumber = '',
    this.fullName = '',
    this.currentAddress = '',
    this.warning,
    this.aadhaarMatched = false,
  });
}

class KycSubmitResult {
  final String submissionId;
  final String verificationStatus;
  final bool requiresAdminReview;

  const KycSubmitResult({
    required this.submissionId,
    required this.verificationStatus,
    required this.requiresAdminReview,
  });
}

class KycRepository {
  KycRepository(this._svc);
  final AppwriteService _svc;

  Map<String, dynamic> _decodeExecution(String raw, int statusCode) {
    if (raw.trim().isEmpty) {
      throw Exception('KYC service unavailable ($statusCode). Please try again.');
    }
    try {
      return (jsonDecode(raw) as Map).cast<String, dynamic>();
    } catch (_) {
      throw Exception('KYC service returned an invalid response. Try again.');
    }
  }

  Future<void> _ensureAuthed() async {
    try {
      await _svc.account.get();
    } on AppwriteException catch (_) {
      throw Exception(
        'Your session expired. Please sign in again, then continue KYC.',
      );
    }
  }

  Future<Map<String, dynamic>> _runKyc(Map<String, dynamic> body) async {
    await _ensureAuthed();
    try {
      final res = await _svc.functions.createExecution(
        functionId: AppEnv.fnKycSubmit,
        body: jsonEncode(body),
        xasync: false,
      );
      final map = _decodeExecution(res.responseBody, res.responseStatusCode);
      if (res.status == 'failed' ||
          res.responseStatusCode >= 400 ||
          map['ok'] != true) {
        final err = (map['error'] as String?)?.trim();
        if (err != null && err.toLowerCase().contains('unauthor')) {
          throw Exception(
            'Your session expired. Please sign in again, then continue KYC.',
          );
        }
        throw Exception(err?.isNotEmpty == true
            ? err!
            : 'Could not process KYC. Try again.');
      }
      return map;
    } on AppwriteException catch (e) {
      if (e.code == 401 || e.code == 403) {
        throw Exception(
          'Your session expired. Please sign in again, then continue KYC.',
        );
      }
      throw Exception(
        e.message?.trim().isNotEmpty == true
            ? e.message!.trim()
            : 'Could not process KYC. Try again.',
      );
    }
  }

  Future<models.User> _me() async {
    await _ensureAuthed();
    return _svc.account.get();
  }

  Future<String> uploadKycImage(String path, {required String label}) async {
    final me = await _me();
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
        bucketId: AppEnv.kycBucket,
        fileId: ID.unique(),
        file: InputFile.fromPath(
          path: path,
          filename: '${label}_${me.$id}.$ext',
        ),
        // Only grant permissions this user owns. Granting team:admins from the
        // client returns 401 ("not allowed to grant") and looked like a session
        // expiry. Admin access is attached server-side in kyc-submit.
        permissions: [
          Permission.read(Role.user(me.$id)),
          Permission.update(Role.user(me.$id)),
          Permission.delete(Role.user(me.$id)),
        ],
      );
      return file.$id;
    } on AppwriteException catch (e) {
      final msg = (e.message ?? '').toLowerCase();
      if (e.code == 401 || e.code == 403) {
        if (msg.contains('permission') || msg.contains('not authorized')) {
          throw Exception(
            'Could not upload document (permission denied). Please try again.',
          );
        }
        throw Exception(
          'Your session expired. Please sign in again, then continue KYC.',
        );
      }
      throw Exception(
        e.message?.trim().isNotEmpty == true
            ? e.message!.trim()
            : 'Could not upload document. Try again.',
      );
    }
  }

  Future<KycExtractResult> extractAadhaar({
    required String frontFileId,
    String? backFileId,
    String? candidateAadhaar,
  }) async {
    final map = await _runKyc({
      'action': 'extract_aadhaar',
      'frontFileId': frontFileId,
      if (backFileId != null && backFileId.isNotEmpty) 'backFileId': backFileId,
      if (candidateAadhaar != null && candidateAadhaar.isNotEmpty)
        'candidateAadhaar': candidateAadhaar,
    });
    return KycExtractResult(
      aadhaarNumber: (map['aadhaarNumber'] as String?) ?? '',
      panNumber: (map['panNumber'] as String?) ?? '',
      fullName: (map['fullName'] as String?) ?? '',
      currentAddress: (map['currentAddress'] as String?) ?? '',
      warning: map['warning'] as String?,
      aadhaarMatched: map['aadhaarMatched'] == true,
    );
  }

  Future<KycExtractResult> extractPan({
    required String frontFileId,
  }) async {
    final map = await _runKyc({
      'action': 'extract_pan',
      'frontFileId': frontFileId,
    });
    return KycExtractResult(
      aadhaarNumber: (map['aadhaarNumber'] as String?) ?? '',
      panNumber: (map['panNumber'] as String?) ?? '',
      fullName: (map['fullName'] as String?) ?? '',
      currentAddress: (map['currentAddress'] as String?) ?? '',
      warning: map['warning'] as String?,
    );
  }

  /// Gemini formats Aadhaar-back address into a clean postal line.
  Future<KycExtractResult> extractAddress({
    required String backFileId,
    String? draftAddress,
  }) async {
    final map = await _runKyc({
      'action': 'extract_address',
      'backFileId': backFileId,
      if (draftAddress != null && draftAddress.trim().isNotEmpty)
        'draftAddress': draftAddress.trim(),
    });
    return KycExtractResult(
      currentAddress: (map['currentAddress'] as String?) ?? '',
      warning: map['warning'] as String?,
    );
  }

  Future<KycSubmitResult> submit({
    required String aadhaarFrontFileId,
    required String aadhaarBackFileId,
    required String panFrontFileId,
    String panBackFileId = '',
    required String aadhaarNumber,
    required String panNumber,
    required String fullName,
    required String currentAddress,
  }) async {
    final map = await _runKyc({
      'action': 'submit',
      'aadhaarFrontFileId': aadhaarFrontFileId,
      'aadhaarBackFileId': aadhaarBackFileId,
      'panFrontFileId': panFrontFileId,
      'panBackFileId': panBackFileId,
      'aadhaarNumber': aadhaarNumber,
      'panNumber': panNumber,
      'fullName': fullName,
      'currentAddress': currentAddress,
    });
    return KycSubmitResult(
      submissionId: (map['submissionId'] as String?) ?? '',
      verificationStatus: (map['verificationStatus'] as String?) ?? 'pending',
      requiresAdminReview: map['requiresAdminReview'] == true,
    );
  }
}
