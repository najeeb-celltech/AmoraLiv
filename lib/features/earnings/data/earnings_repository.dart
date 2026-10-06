import 'dart:async';
import 'dart:convert';
import 'package:appwrite/appwrite.dart';
import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';

class PayoutRequest {
  final String id;
  final int coins;
  final int amountInrPaise;
  final int grossAmountInrPaise;
  final int tdsAmountInrPaise;
  final int tdsPct;
  final int netAmountInrPaise;
  final String status;
  final String statusLabel;
  final String destination;
  final String beneficiaryName;
  final DateTime createdAt;
  final DateTime? processedAt;

  PayoutRequest({
    required this.id,
    required this.coins,
    required this.amountInrPaise,
    required this.grossAmountInrPaise,
    required this.tdsAmountInrPaise,
    required this.tdsPct,
    required this.netAmountInrPaise,
    required this.status,
    required this.statusLabel,
    required this.destination,
    required this.beneficiaryName,
    required this.createdAt,
    this.processedAt,
  });

  factory PayoutRequest.fromJson(Map<String, dynamic> j) {
    final status = (j['status'] as String?) ?? 'pending';
    final label = (j['statusLabel'] as String?)?.trim();
    final net = _asInt(j['netAmountInrPaise'] ?? j['amountInrPaise']);
    final gross = _asInt(j['grossAmountInrPaise'] ?? j['amountInrPaise']);
    return PayoutRequest(
      id: (j['id'] as String?) ?? '',
      coins: _asInt(j['coins']),
      amountInrPaise: net,
      grossAmountInrPaise: gross,
      tdsAmountInrPaise: _asInt(j['tdsAmountInrPaise']),
      tdsPct: _asInt(j['tdsPct']),
      netAmountInrPaise: net,
      status: status,
      statusLabel: (label != null && label.isNotEmpty)
          ? label
          : _fallbackStatusLabel(status),
      destination: (j['destination'] as String?) ?? '',
      beneficiaryName: (j['beneficiaryName'] as String?) ?? '',
      createdAt: DateTime.tryParse((j['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      processedAt: DateTime.tryParse((j['processedAt'] as String?) ?? ''),
    );
  }

  static int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? 0;
  }

  static String _fallbackStatusLabel(String status) {
    switch (status) {
      case 'paid':
        return 'Paid';
      case 'approved':
        return 'Approved';
      case 'failed':
        return 'Failed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Pending';
    }
  }
}

class PayoutResult {
  final String requestId;
  final int coins;
  final int amountInrPaise;
  final int grossAmountInrPaise;
  final int tdsAmountInrPaise;
  final int tdsPct;
  final int netAmountInrPaise;
  final String payoutStatus;
  final String message;
  final String destination;

  PayoutResult({
    required this.requestId,
    required this.coins,
    required this.amountInrPaise,
    required this.grossAmountInrPaise,
    required this.tdsAmountInrPaise,
    required this.tdsPct,
    required this.netAmountInrPaise,
    required this.payoutStatus,
    required this.message,
    required this.destination,
  });
}

class EarningsSummary {
  /// Withdrawable coins — earnings for girls, coin balance for boys.
  final int earningsCoins;
  final int lifetimeEarned;
  final int payoutMinCoins;
  final int inrPaisePerCoin;
  final int tdsPct;
  /// `girl` uses platform earnings; `boy` withdraws from coin wallet.
  final String role;
  final bool kycCompleted;
  final String verificationStatus;
  EarningsSummary({
    required this.earningsCoins,
    required this.lifetimeEarned,
    required this.payoutMinCoins,
    required this.inrPaisePerCoin,
    this.tdsPct = 5,
    this.role = 'girl',
    this.kycCompleted = false,
    this.verificationStatus = 'none',
  });

  bool get isBoyWallet => role == 'boy';

  bool get kycApproved =>
      kycCompleted && verificationStatus.toLowerCase() == 'approved';

  bool get kycPendingReview =>
      verificationStatus.toLowerCase() == 'pending';

  bool get kycRejected => verificationStatus.toLowerCase() == 'rejected';
}

class PayoutMethod {
  final String id;
  final String type; // upi | bank
  final String label;
  final String upi;
  final String accountNumberMasked;
  final String ifsc;
  final String beneficiaryName;
  final String verifiedName;
  final bool isDefault;

  PayoutMethod({
    required this.id,
    required this.type,
    required this.label,
    required this.upi,
    required this.accountNumberMasked,
    required this.ifsc,
    required this.beneficiaryName,
    required this.verifiedName,
    required this.isDefault,
  });

  factory PayoutMethod.fromJson(Map<String, dynamic> j) => PayoutMethod(
        id: j['id'] as String,
        type: j['type'] as String? ?? 'upi',
        label: j['label'] as String? ?? '',
        upi: j['upi'] as String? ?? '',
        accountNumberMasked: j['accountNumberMasked'] as String? ?? '',
        ifsc: j['ifsc'] as String? ?? '',
        beneficiaryName: j['beneficiaryName'] as String? ?? '',
        verifiedName: j['verifiedName'] as String? ?? '',
        isDefault: j['isDefault'] == true,
      );

  String get subtitle {
    if (type == 'upi') {
      final name = verifiedName.isNotEmpty ? verifiedName : beneficiaryName;
      return name.isEmpty ? upi : '$name · $upi';
    }
    final name = beneficiaryName;
    final acc = accountNumberMasked.isEmpty ? '' : accountNumberMasked;
    return [name, ifsc, acc].where((s) => s.isNotEmpty).join(' · ');
  }
}

class EarningsRepository {
  EarningsRepository(this._svc);
  final AppwriteService _svc;

  static String _stringifyError(dynamic err) {
    if (err == null) return 'Request failed';
    if (err is String) {
      final s = err.trim();
      if (s.isEmpty || s == '[object Object]' || s.contains('Instance of')) {
        return 'Request failed. Please try again.';
      }
      return s;
    }
    if (err is Map) {
      final desc = err['description'] ?? err['message'] ?? err['error'];
      if (desc != null) return _stringifyError(desc);
      try {
        return jsonEncode(err);
      } catch (_) {
        return 'Request failed';
      }
    }
    final s = err.toString();
    if (s.contains('Instance of') || s.contains('[object Object]')) {
      return 'Request failed. Please try again.';
    }
    return s;
  }

  Future<Map<String, dynamic>> _exec(Map<String, dynamic> body) async {
    final res = await _svc.functions.createExecution(
      functionId: AppEnv.fnPayoutRequest,
      body: jsonEncode(body),
      xasync: false,
    );
    if (res.responseBody.trim().isEmpty) {
      throw Exception(
          'Could not reach payout service (${res.responseStatusCode}). Try again.');
    }
    Map<String, dynamic> j;
    try {
      final decoded = jsonDecode(res.responseBody);
      if (decoded is! Map) {
        throw Exception('Payout service returned an invalid response.');
      }
      j = Map<String, dynamic>.from(decoded);
    } catch (e) {
      if (e is Exception && e.toString().contains('invalid response')) rethrow;
      throw Exception('Payout service returned an invalid response.');
    }
    if (j['ok'] != true) {
      final err = _stringifyError(j['error']);
      if (err.toLowerCase().contains('unauthenticated')) {
        throw Exception('Session expired. Please sign out and sign in again.');
      }
      throw Exception(err);
    }
    return j;
  }

  Future<({EarningsSummary summary, List<PayoutRequest> payouts, List<PayoutMethod> methods})>
      bootstrap() async {
    unawaited(_exec({'action': 'ping'}).catchError((_) => <String, dynamic>{}));
    try {
      final j = await _exec({'action': 'bootstrap'});
      final summaryMap = Map<String, dynamic>.from(j['summary'] as Map? ?? {});
      return (
        summary: _summaryFromMap(summaryMap),
        payouts: ((j['payouts'] as List?) ?? const [])
            .map((e) => PayoutRequest.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        methods: ((j['methods'] as List?) ?? const [])
            .map((e) => PayoutMethod.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
    } catch (_) {
      final results = await Future.wait([
        loadSummary(),
        myPayouts().catchError((_) => <PayoutRequest>[]),
        listMethods().catchError((_) => <PayoutMethod>[]),
      ]);
      return (
        summary: results[0] as EarningsSummary,
        payouts: results[1] as List<PayoutRequest>,
        methods: results[2] as List<PayoutMethod>,
      );
    }
  }

  EarningsSummary _summaryFromMap(Map<String, dynamic> j) {
    return EarningsSummary(
      earningsCoins: (j['earningsCoins'] as num?)?.toInt() ?? 0,
      lifetimeEarned: (j['lifetimeEarned'] as num?)?.toInt() ?? 0,
      payoutMinCoins: (j['payoutMinCoins'] as num?)?.toInt() ?? 500,
      inrPaisePerCoin: (j['inrPaisePerCoin'] as num?)?.toInt() ?? 50,
      tdsPct: (j['tdsPct'] as num?)?.toInt() ?? 5,
      role: (j['role'] as String?) ?? 'girl',
      kycCompleted: j['kycCompleted'] == true,
      verificationStatus: (j['verificationStatus'] as String?) ?? 'none',
    );
  }

  Future<EarningsSummary> loadSummary() async {
    final me = await _svc.account.get();
    final results = await Future.wait([
      _svc.databases.listDocuments(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.usersCollection,
        queries: [Query.equal('authId', me.$id), Query.limit(1)],
      ),
      _svc.databases.listDocuments(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.walletsCollection,
        queries: [Query.equal('userId', me.$id), Query.limit(1)],
      ),
      _svc.databases.listDocuments(
        databaseId: AppEnv.databaseId,
        collectionId: AppEnv.pricingConfigCollection,
        queries: [Query.limit(1)],
      ),
    ]);
    final profileRes = results[0];
    final wRes = results[1];
    final pcRes = results[2];
    final profile =
        profileRes.documents.isEmpty ? <String, dynamic>{} : profileRes.documents.first.data;
    final role = (profile['role'] as String?) ?? 'girl';
    final kycCompleted = profile['kycCompleted'] == true;
    final verificationStatus =
        (profile['verificationStatus'] as String?) ?? 'none';
    final w = wRes.documents.isEmpty ? {} : wRes.documents.first.data;
    final pc = pcRes.documents.first.data;

    final earnings = (w['earningsCoins'] as num?)?.toInt() ?? 0;
    final coinBalance = (w['coinBalance'] as num?)?.toInt() ?? 0;

    return EarningsSummary(
      earningsCoins: role == 'boy' ? coinBalance : earnings,
      lifetimeEarned: role == 'boy'
          ? coinBalance
          : ((w['lifetimeEarned'] as num?)?.toInt() ?? 0),
      payoutMinCoins: (pc['payoutMinCoins'] as num).toInt(),
      inrPaisePerCoin: (pc['inrPaisePerCoin'] as num).toInt(),
      tdsPct: (pc['tdsPct'] as num?)?.toInt() ?? 5,
      role: role,
      kycCompleted: kycCompleted,
      verificationStatus: verificationStatus,
    );
  }

  Future<List<PayoutRequest>> myPayouts() async {
    final j = await _exec({'action': 'list_history'});
    final list = (j['payouts'] as List?) ?? const [];
    return list
        .map((e) => PayoutRequest.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<List<PayoutMethod>> listMethods() async {
    final j = await _exec({'action': 'list_methods'});
    final list = (j['methods'] as List?) ?? const [];
    return list
        .map((e) => PayoutMethod.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<({String upi, String verifiedName, bool nameAvailable})> validateUpi(
      String upi) async {
    final j = await _exec({'action': 'validate_upi', 'upi': upi});
    final verified = j['verifiedName'] as String? ?? '';
    return (
      upi: j['upi'] as String? ?? upi,
      verifiedName: verified,
      nameAvailable: j['nameAvailable'] == true && verified.trim().isNotEmpty,
    );
  }

  Future<PayoutMethod> saveUpiMethod({
    required String upi,
    bool isDefault = false,
  }) async {
    final j = await _exec({
      'action': 'save_method',
      'type': 'upi',
      'upi': upi,
      'isDefault': isDefault,
    });
    return PayoutMethod.fromJson(Map<String, dynamic>.from(j['method'] as Map));
  }

  Future<PayoutMethod> saveBankMethod({
    required String accountNumber,
    required String ifsc,
    required String beneficiaryName,
    bool isDefault = false,
  }) async {
    final j = await _exec({
      'action': 'save_method',
      'type': 'bank',
      'accountNumber': accountNumber,
      'ifsc': ifsc,
      'beneficiaryName': beneficiaryName,
      'isDefault': isDefault,
    });
    return PayoutMethod.fromJson(Map<String, dynamic>.from(j['method'] as Map));
  }

  Future<void> deleteMethod(String methodId) async {
    await _exec({'action': 'delete_method', 'methodId': methodId});
  }

  Future<PayoutResult> requestPayout({
    required int coins,
    String? methodId,
    String? upi,
    String? accountNumber,
    String? ifsc,
    String? beneficiaryName,
    String? verifiedName,
    bool alreadyVerified = false,
    bool saveMethod = true,
  }) async {
    final j = await _exec({
      'action': 'request',
      'coins': coins,
      if (methodId != null && methodId.isNotEmpty) 'methodId': methodId,
      if (upi != null && upi.isNotEmpty) 'upi': upi,
      if (accountNumber != null && accountNumber.isNotEmpty)
        'accountNumber': accountNumber,
      if (ifsc != null && ifsc.isNotEmpty) 'ifsc': ifsc,
      if (beneficiaryName != null && beneficiaryName.isNotEmpty)
        'beneficiaryName': beneficiaryName,
      if (verifiedName != null && verifiedName.isNotEmpty)
        'verifiedName': verifiedName,
      'alreadyVerified': alreadyVerified,
      'saveMethod': saveMethod,
    });
    final net = (j['netAmountInrPaise'] as num?)?.toInt() ??
        (j['amountInrPaise'] as num?)?.toInt() ??
        0;
    return PayoutResult(
      requestId: j['requestId'] as String? ?? '',
      coins: (j['coins'] as num?)?.toInt() ?? coins,
      amountInrPaise: net,
      grossAmountInrPaise: (j['grossAmountInrPaise'] as num?)?.toInt() ?? net,
      tdsAmountInrPaise: (j['tdsAmountInrPaise'] as num?)?.toInt() ?? 0,
      tdsPct: (j['tdsPct'] as num?)?.toInt() ?? 0,
      netAmountInrPaise: net,
      payoutStatus: j['payoutStatus'] as String? ?? 'approved',
      message: j['message'] as String? ??
          'Payout submitted and is being processed',
      destination: j['destination'] as String? ?? '',
    );
  }
}
