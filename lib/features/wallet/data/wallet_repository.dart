import 'dart:convert';

import 'package:appwrite/appwrite.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';

class CoinPackage {
  final String id;
  final String title;
  final int coins;
  final int bonusCoins;
  final int priceInrPaise;
  CoinPackage({
    required this.id,
    required this.title,
    required this.coins,
    required this.bonusCoins,
    required this.priceInrPaise,
  });
}

class WalletState {
  final int coinBalance;
  final int earningsCoins;
  final int lifetimeSpent;
  final int lifetimeEarned;
  final String? vipTier;
  WalletState({
    required this.coinBalance,
    required this.earningsCoins,
    required this.lifetimeSpent,
    required this.lifetimeEarned,
    this.vipTier,
  });
}

class WalletTransaction {
  final String id;
  final String type;
  final int coins;
  final String? refType;
  final String? note;
  final DateTime createdAt;
  WalletTransaction({
    required this.id,
    required this.type,
    required this.coins,
    this.refType,
    this.note,
    required this.createdAt,
  });

  String get displayTitle {
    switch (type) {
      case 'purchase':
        return 'Coin purchase';
      case 'call_debit':
        return 'Session';
      case 'call_credit':
        return 'Session earnings';
      case 'chat_debit':
      case 'message_debit':
        return 'Chat';
      case 'chat_credit':
      case 'message_credit':
        return 'Chat earnings';
      case 'payout':
      case 'payout_debit':
        return 'Payout';
      case 'bonus':
        if (refType == 'referral_signup') return 'Referral signup bonus';
        if (refType == 'referral_rc') return 'Referral recharge bonus';
        if (refType == 'referral_wd') return 'Referral withdrawal bonus';
        if (refType == 'rs_in') return 'Coins from reseller';
        return note?.trim().isNotEmpty == true ? note! : 'Bonus';
      case 'admin_adjust':
        if (refType == 'rs_stock') return 'Reseller stock';
        if (refType == 'rs_out') return 'Sent to user';
        return 'Admin adjustment';
      default:
        return type.replaceAll('_', ' ');
    }
  }

  bool get isPayIn {
    if (coins <= 0) return false;
    return type == 'purchase' ||
        type == 'call_credit' ||
        type == 'message_credit' ||
        type == 'chat_credit' ||
        type == 'bonus' ||
        type == 'admin_adjust';
  }
}

class CreateOrderResult {
  final String orderId;
  final int amountInrPaise;
  final String keyId;
  final int coins;
  final int bonusCoins;
  CreateOrderResult({
    required this.orderId,
    required this.amountInrPaise,
    required this.keyId,
    required this.coins,
    required this.bonusCoins,
  });

  int get totalCoins => coins + bonusCoins;
}

class ConfirmPaymentResult {
  final int credited;
  final bool idempotent;
  ConfirmPaymentResult({required this.credited, required this.idempotent});
}

int _asInt(dynamic v) {
  if (v is int) return v;
  if (v is num) return v.round();
  return int.tryParse('$v') ?? 0;
}

class WalletRepository {
  WalletRepository(this._svc);
  final AppwriteService _svc;

  Map<String, dynamic> _decodeExecution(String raw, int statusCode) {
    if (raw.trim().isEmpty) {
      throw Exception(
        'Could not reach payment service ($statusCode). Please try again.',
      );
    }
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      throw Exception('Payment service returned an invalid response. Try again.');
    }
  }

  /// Keep the create-order function warm so checkout starts faster.
  Future<void> warmCheckout() async {
    try {
      await _svc.functions.createExecution(
        functionId: AppEnv.fnRazorpayCreateOrder,
        body: jsonEncode({'action': 'ping'}),
        xasync: true,
      );
    } catch (_) {}
  }

  Future<WalletState> loadWallet() async {
    final me = await _svc.account.get();
    var res = await _svc.databases.listDocuments(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.walletsCollection,
      queries: [Query.equal('userId', me.$id), Query.limit(1)],
    );
    if (res.documents.isEmpty) {
      // Repair accounts that finished signup before wallet create was allowed.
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
        res = await _svc.databases.listDocuments(
          databaseId: AppEnv.databaseId,
          collectionId: AppEnv.walletsCollection,
          queries: [Query.equal('userId', me.$id), Query.limit(1)],
        );
      } on AppwriteException {
        return WalletState(
          coinBalance: 0,
          earningsCoins: 0,
          lifetimeSpent: 0,
          lifetimeEarned: 0,
        );
      }
    }
    if (res.documents.isEmpty) {
      return WalletState(
        coinBalance: 0,
        earningsCoins: 0,
        lifetimeSpent: 0,
        lifetimeEarned: 0,
      );
    }
    final d = res.documents.first.data;
    final rawVipTier = (d['vipTier'] ??
            d['vip_tier'] ??
            d['vipStatus'] ??
            d['vip_status'] ??
            d['vipLevel'] ??
            d['vip_level'])
        ?.toString()
        .trim();
    return WalletState(
      coinBalance: (d['coinBalance'] as int?) ?? 0,
      earningsCoins: (d['earningsCoins'] as int?) ?? 0,
      lifetimeSpent: (d['lifetimeSpent'] as int?) ?? 0,
      lifetimeEarned: (d['lifetimeEarned'] as int?) ?? 0,
      vipTier: (rawVipTier != null && rawVipTier.isNotEmpty) ? rawVipTier : null,
    );
  }

  static List<CoinPackage>? _packCache;
  static DateTime? _packCacheAt;

  Future<List<CoinPackage>> listPackages({bool force = false}) async {
    if (!force &&
        _packCache != null &&
        _packCacheAt != null &&
        DateTime.now().difference(_packCacheAt!) < const Duration(minutes: 8)) {
      return _packCache!;
    }
    final res = await _svc.databases.listDocuments(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.coinPackagesCollection,
      queries: [
        Query.equal('isActive', true),
        Query.orderAsc('sortOrder'),
        Query.limit(50),
      ],
    );
    final packs = res.documents
        .map(
          (d) => CoinPackage(
            id: d.$id,
            title: d.data['title'] as String,
            coins: _asInt(d.data['coins']),
            bonusCoins: _asInt(d.data['bonusCoins']),
            priceInrPaise: _asInt(d.data['priceInrPaise']),
          ),
        )
        .toList();
    _packCache = packs;
    _packCacheAt = DateTime.now();
    return packs;
  }

  Future<CreateOrderResult> createOrder(String packageId) async {
    final res = await _svc.functions.createExecution(
      functionId: AppEnv.fnRazorpayCreateOrder,
      body: jsonEncode({
        'action': 'create_order',
        'packageId': packageId,
      }),
      xasync: false,
    );
    final j = _decodeExecution(res.responseBody, res.responseStatusCode);
    if (j['ok'] != true) {
      final err = (j['error'] ?? 'order failed').toString();
      if (err.toLowerCase().contains('unauthenticated')) {
        throw Exception('Session expired. Please sign out and sign in again.');
      }
      if (err.toLowerCase().contains('authentication failed')) {
        throw Exception(
          'Payment gateway auth failed. Please try again in a moment.',
        );
      }
      throw Exception(err);
    }
    final keyId = (j['keyId'] as String?)?.trim();
    if (keyId == null || keyId.isEmpty) {
      throw Exception('Payment key missing from server. Contact support.');
    }
    final amount = _asInt(j['amountInrPaise']);
    final orderId = (j['orderId'] as String?)?.trim() ?? '';
    if (orderId.isEmpty || amount < 100) {
      throw Exception('Payment order was incomplete. Please try again.');
    }
    return CreateOrderResult(
      orderId: orderId,
      amountInrPaise: amount,
      keyId: keyId,
      coins: _asInt(j['coins']),
      bonusCoins: _asInt(j['bonusCoins']),
    );
  }

  /// Verify Razorpay checkout signature and credit coins immediately
  /// (does not wait for the webhook).
  Future<ConfirmPaymentResult> confirmPayment({
    required String orderId,
    required String paymentId,
    required String signature,
  }) async {
    final res = await _svc.functions.createExecution(
      functionId: AppEnv.fnRazorpayCreateOrder,
      body: jsonEncode({
        'action': 'confirm_payment',
        'orderId': orderId,
        'paymentId': paymentId,
        'signature': signature,
      }),
      xasync: false,
    );
    final j = _decodeExecution(res.responseBody, res.responseStatusCode);
    if (j['ok'] != true) {
      throw Exception(
        (j['error'] ?? 'Could not confirm payment. Please contact support.')
            .toString(),
      );
    }
    return ConfirmPaymentResult(
      credited: (j['credited'] as int?) ?? 0,
      idempotent: j['idempotent'] == true,
    );
  }

  Future<List<WalletTransaction>> loadTransactions({int limit = 30}) async {
    final me = await _svc.account.get();
    final res = await _svc.databases.listDocuments(
      databaseId: AppEnv.databaseId,
      collectionId: AppEnv.walletTransactionsCollection,
      queries: [
        Query.equal('userId', me.$id),
        Query.orderDesc('\$createdAt'),
        Query.limit(limit),
      ],
    );
    return res.documents
        .map(
          (d) => WalletTransaction(
            id: d.$id,
            type: d.data['type'] as String,
            coins: d.data['coins'] as int,
            refType: d.data['refType'] as String?,
            note: d.data['note'] as String?,
            createdAt: DateTime.tryParse(d.$createdAt) ?? DateTime.now(),
          ),
        )
        .toList();
  }
}
