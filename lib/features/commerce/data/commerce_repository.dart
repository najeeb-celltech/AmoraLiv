import 'dart:convert';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';

class BadgeRule {
  final String id;
  final String key;
  final String label;
  final int minCoins;
  final int windowDays;
  final int minPurchases;
  final String color;
  final String imageFileId;
  BadgeRule({
    required this.id,
    required this.key,
    required this.label,
    required this.minCoins,
    required this.windowDays,
    required this.minPurchases,
    required this.color,
    required this.imageFileId,
  });

  factory BadgeRule.fromJson(Map<String, dynamic> j) => BadgeRule(
        id: (j['id'] as String?) ?? '',
        key: (j['key'] as String?) ?? '',
        label: (j['label'] as String?) ?? '',
        minCoins: (j['minCoins'] as num?)?.toInt() ?? 0,
        windowDays: (j['windowDays'] as num?)?.toInt() ?? 30,
        minPurchases: (j['minPurchases'] as num?)?.toInt() ?? 0,
        color: (j['color'] as String?) ?? '#f12cce',
        imageFileId: (j['imageFileId'] as String?) ?? '',
      );
}

class CommerceConfig {
  final int badgeWindowDays;
  final int resellerMinTransfer;
  final int resellerMaxTransfer;
  final int resellerDailyLimit;
  final bool resellerEnabled;
  CommerceConfig({
    required this.badgeWindowDays,
    required this.resellerMinTransfer,
    required this.resellerMaxTransfer,
    required this.resellerDailyLimit,
    required this.resellerEnabled,
  });

  factory CommerceConfig.fromJson(Map<String, dynamic>? j) => CommerceConfig(
        badgeWindowDays: (j?['badgeWindowDays'] as num?)?.toInt() ?? 30,
        resellerMinTransfer: (j?['resellerMinTransfer'] as num?)?.toInt() ?? 50,
        resellerMaxTransfer: (j?['resellerMaxTransfer'] as num?)?.toInt() ?? 20000,
        resellerDailyLimit: (j?['resellerDailyLimit'] as num?)?.toInt() ?? 50000,
        resellerEnabled: j?['resellerEnabled'] != false,
      );
}

class CommerceMe {
  final String resellerStatus;
  final String purchaseBadgeKey;
  final String purchaseBadgeLabel;
  final String purchaseBadgeColor;
  final String purchaseBadgeImageFileId;
  final int purchaseWindowCoins;
  final CommerceConfig config;
  final List<BadgeRule> rules;
  final String? applicationStatus;
  CommerceMe({
    required this.resellerStatus,
    required this.purchaseBadgeKey,
    required this.purchaseBadgeLabel,
    required this.purchaseBadgeColor,
    required this.purchaseBadgeImageFileId,
    required this.purchaseWindowCoins,
    required this.config,
    required this.rules,
    this.applicationStatus,
  });

  bool get isReseller => resellerStatus == 'approved';
  bool get isPending => resellerStatus == 'pending';
}

class ResellerHit {
  final String authId;
  final String displayName;
  final String avatarFileId;
  ResellerHit({
    required this.authId,
    required this.displayName,
    required this.avatarFileId,
  });

  factory ResellerHit.fromJson(Map<String, dynamic> j) => ResellerHit(
        authId: (j['authId'] as String?) ?? '',
        displayName: (j['displayName'] as String?)?.trim().isNotEmpty == true
            ? (j['displayName'] as String).trim()
            : 'AmoraLiv user',
        avatarFileId: (j['avatarFileId'] as String?) ?? '',
      );
}

class CommerceUserHit {
  final String authId;
  final String displayName;
  final String avatarFileId;
  CommerceUserHit({
    required this.authId,
    required this.displayName,
    required this.avatarFileId,
  });
}

class CommerceRepository {
  CommerceRepository(this._svc);
  final AppwriteService _svc;

  Map<String, dynamic> _decode(String raw) {
    if (raw.trim().isEmpty) throw Exception('Could not reach commerce service.');
    final data = jsonDecode(raw);
    if (data is! Map) throw Exception('Invalid commerce response.');
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> _exec(Map<String, dynamic> body) async {
    final res = await _svc.functions.createExecution(
      functionId: AppEnv.fnCommerce,
      body: jsonEncode(body),
      xasync: false,
    );
    final j = _decode(res.responseBody);
    if (j['ok'] != true) {
      throw Exception((j['error'] ?? 'Request failed').toString());
    }
    return j;
  }

  Future<CommerceMe> mine() async {
    final j = await _exec({'action': 'mine'});
    final app = j['application'] as Map?;
    return CommerceMe(
      resellerStatus: (j['resellerStatus'] as String?) ?? 'none',
      purchaseBadgeKey: (j['purchaseBadgeKey'] as String?) ?? '',
      purchaseBadgeLabel: (j['purchaseBadgeLabel'] as String?) ?? '',
      purchaseBadgeColor: (j['purchaseBadgeColor'] as String?) ?? '#f12cce',
      purchaseBadgeImageFileId: (j['purchaseBadgeImageFileId'] as String?) ?? '',
      purchaseWindowCoins: (j['purchaseWindowCoins'] as num?)?.toInt() ?? 0,
      config: CommerceConfig.fromJson(j['config'] as Map<String, dynamic>?),
      rules: ((j['rules'] as List?) ?? const [])
          .map((e) => BadgeRule.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      applicationStatus: app == null ? null : app['status'] as String?,
    );
  }

  Future<void> apply({
    required String legalName,
    required String phone,
    required String city,
    required String paymentDetails,
    required String note,
  }) async {
    await _exec({
      'action': 'apply',
      'legalName': legalName,
      'phone': phone,
      'city': city,
      'paymentDetails': paymentDetails,
      'note': note,
    });
  }

  Future<List<ResellerHit>> listResellers() async {
    final j = await _exec({'action': 'listResellers'});
    return ((j['resellers'] as List?) ?? const [])
        .map((e) => ResellerHit.fromJson(Map<String, dynamic>.from(e as Map)))
        .where((u) => u.authId.isNotEmpty)
        .toList();
  }

  Future<List<CommerceUserHit>> searchUsers(String query) async {
    final j = await _exec({'action': 'searchUsers', 'query': query});
    return ((j['users'] as List?) ?? const [])
        .map(
          (e) => CommerceUserHit(
            authId: (e['authId'] as String?) ?? '',
            displayName: (e['displayName'] as String?) ?? 'AmoraLiv user',
            avatarFileId: (e['avatarFileId'] as String?) ?? '',
          ),
        )
        .where((u) => u.authId.isNotEmpty)
        .toList();
  }

  Future<void> transfer({
    required String toUserId,
    required int coins,
    String note = '',
  }) async {
    await _exec({
      'action': 'transfer',
      'toUserId': toUserId,
      'coins': coins,
      'note': note,
    });
  }
}
