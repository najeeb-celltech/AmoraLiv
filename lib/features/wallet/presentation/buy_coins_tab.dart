import 'dart:async';

import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../../notifications/presentation/unread_notifications_provider.dart';
import '../data/wallet_repository.dart';
import 'purchase_result_screens.dart';
import 'wallet_providers.dart';

/// Coin balance + Razorpay packs. Shown to every role (buyers and creators).
class BuyCoinsTab extends ConsumerStatefulWidget {
  const BuyCoinsTab({super.key});

  @override
  ConsumerState<BuyCoinsTab> createState() => _BuyCoinsTabState();
}

class _BuyCoinsTabState extends ConsumerState<BuyCoinsTab>
    with WidgetsBindingObserver {
  WalletState? _wallet;
  List<CoinPackage> _packs = [];
  bool _loading = true;
  bool _buying = false;
  bool _checkoutOpen = false;
  bool _settlingShown = false;
  late final Razorpay _razorpay;
  CreateOrderResult? _activeOrder;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
    final repo = ref.read(walletRepositoryProvider);
    unawaited(repo.warmCheckout());
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _razorpay.clear();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (_checkoutOpen || _settlingShown) {
      _coverWhileCrediting();
      return;
    }
    unawaited(_refresh(showSpinner: _wallet == null));
  }

  void _coverWhileCrediting() {
    if (!mounted || _settlingShown) return;
    _settlingShown = true;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: true,
        fullscreenDialog: true,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => PurchaseSettlingScreen(),
      ),
    );
  }

  Future<void> _replaceSettlingWith(Widget page) async {
    if (!mounted) return;
    final route = MaterialPageRoute<void>(builder: (_) => page);
    if (_settlingShown) {
      _settlingShown = false;
      await Navigator.of(context).pushReplacement(route);
      return;
    }
    await Navigator.of(context).push(route);
  }

  Future<void> _dismissSettling() async {
    if (!mounted || !_settlingShown) return;
    _settlingShown = false;
    Navigator.of(context).pop();
  }

  Future<void> _refresh({bool showSpinner = true}) async {
    if (showSpinner && mounted) setState(() => _loading = true);
    try {
      final repo = ref.read(walletRepositoryProvider);
      final results = await Future.wait([
        repo.loadWallet(),
        repo.listPackages(),
      ]);
      if (!mounted) return;
      setState(() {
        _wallet = results[0] as WalletState;
        _packs = results[1] as List<CoinPackage>;
      });
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _buy(CoinPackage pack) async {
    if (_buying) return;
    setState(() => _buying = true);
    try {
      final repo = ref.read(walletRepositoryProvider);
      final results = await Future.wait<Object>([
        repo.createOrder(pack.id),
        sl<AppwriteService>().account.get(),
      ]);
      final order = results[0] as CreateOrderResult;
      final me = results[1] as models.User;
      _activeOrder = order;
      if (!mounted) return;
      setState(() {
        _buying = false;
        _checkoutOpen = true;
      });
      final options = <String, dynamic>{
        'key': order.keyId,
        'amount': order.amountInrPaise,
        'currency': 'INR',
        'name': 'AmoraLiv',
        'description':
            '${pack.coins}${pack.bonusCoins > 0 ? " + ${pack.bonusCoins} bonus" : ""} coins',
        'order_id': order.orderId,
        'theme': {'color': '#f12cce'},
        'retry': {'enabled': true, 'max_count': 1},
      };
      final prefill = <String, String>{};
      final email = me.email.trim();
      if (email.contains('@')) prefill['email'] = email;
      final contact = _razorpayContact(me.phone);
      if (contact != null) prefill['contact'] = contact;
      if (prefill.isNotEmpty) options['prefill'] = prefill;
      _razorpay.open(options);
    } catch (e) {
      if (!mounted) return;
      setState(() => _buying = false);
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PurchaseFailureScreen(message: e.toString()),
        ),
      );
    }
  }

  Future<void> _onPaymentSuccess(PaymentSuccessResponse r) async {
    final order = _activeOrder;
    if (!mounted) return;
    _checkoutOpen = false;
    _coverWhileCrediting();

    final orderId = r.orderId ?? order?.orderId ?? '';
    final paymentId = r.paymentId ?? '';
    final signature = r.signature ?? '';

    try {
      if (orderId.isNotEmpty && paymentId.isNotEmpty && signature.isNotEmpty) {
        await ref.read(walletRepositoryProvider).confirmPayment(
              orderId: orderId,
              paymentId: paymentId,
              signature: signature,
            );
      }
    } catch (e) {
      if (!mounted) return;
      await _replaceSettlingWith(
        PurchaseFailureScreen(
          message:
              'Payment received but coins were not credited yet: $e. Pull to refresh, or contact support with payment ID $paymentId.',
        ),
      );
      unawaited(_refresh(showSpinner: false));
      return;
    }

    if (!mounted) return;
    await _replaceSettlingWith(
      PurchaseSuccessScreen(
        coins: order?.coins ?? 0,
        bonusCoins: order?.bonusCoins ?? 0,
      ),
    );
    unawaited(_refresh(showSpinner: false));
    ref.read(unreadNotificationsProvider.notifier).refresh();
    ref.read(walletRefreshTickProvider.notifier).state++;
  }

  Future<void> _onPaymentError(PaymentFailureResponse r) async {
    if (!mounted) return;
    _checkoutOpen = false;
    await _dismissSettling();
    if (!mounted) return;
    final raw = (r.message ?? '').trim();
    final lower = raw.toLowerCase();
    String message;
    if (raw.isEmpty || lower.contains('payment cancelled') || r.code == 2) {
      message = 'Payment was cancelled.';
    } else if (lower.contains('authentication') || lower.contains('key')) {
      message =
          'Payment gateway could not authenticate. Check Razorpay keys and try again.';
    } else {
      message = raw;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PurchaseFailureScreen(message: message),
      ),
    );
  }

  String? _razorpayContact(String? raw) {
    final digits = (raw ?? '').replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) return digits.substring(digits.length - 10);
    return null;
  }

  void _onExternalWallet(ExternalWalletResponse r) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('External wallet: ${r.walletName}')),
    );
  }

  String _inr(int paise) => '₹${(paise / 100).toStringAsFixed(0)}';

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(walletRefreshTickProvider, (prev, next) {
      if (prev == next) return;
      if (_checkoutOpen || _settlingShown) return;
      unawaited(_refresh(showSpinner: _wallet == null));
    });

    final vox = context.amoraliv;
    return Stack(
      children: [
        if (_loading)
          AmoraLivWalletShimmer()
        else
          RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                _balanceCard(),
                SizedBox(height: 24),
                _sectionTitle('Coin packs', LucideIcons.coins),
                SizedBox(height: 12),
                if (_packs.isEmpty)
                  Text(
                    'No coin packs are available right now. Pull to refresh, or try again later.',
                    style: TextStyle(
                      color: vox.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                else
                  ..._packs.map(_packCard),
                SizedBox(height: 8),
                Text(
                  'Anyone can buy coins here. Use them for gifts in live rooms.',
                  style: TextStyle(
                    color: vox.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        if (_buying)
          Positioned.fill(
            child: ColoredBox(
              color: context.amoraliv.ink.withValues(alpha: 0.35),
              child: Center(
                child: Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 28, vertical: 22),
                  decoration: BoxDecoration(
                    color: vox.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: vox.border),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 36,
                        height: 36,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      ),
                      SizedBox(height: 14),
                      Text(
                        'Preparing checkout…',
                        style: TextStyle(
                          color: vox.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'This can take a few seconds',
                        style: TextStyle(color: vox.muted, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _balanceCard() {
    final bal = _wallet?.coinBalance ?? 0;
    return Container(
      padding: EdgeInsets.fromLTRB(22, 22, 22, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFA22CC).withValues(alpha: 0.32),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Color(0xFFFFC700),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Color(0xFFE6A800),
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12),
              Text('Coin balance',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15)),
            ],
          ),
          SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$bal',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 42,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1),
              ),
              SizedBox(width: 6),
              Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text('coins',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          SizedBox(height: 6),
          Text(
            'Lifetime spent · ${_wallet?.lifetimeSpent ?? 0}',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 13,
                fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String label, IconData icon) {
    final ink = context.amoraliv.ink;
    return Row(
      children: [
        Icon(icon, size: 18, color: ink),
        SizedBox(width: 8),
        Text(label,
            style: TextStyle(
                color: ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3)),
      ],
    );
  }

  Widget _packCard(CoinPackage p) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: AmoraLivCard(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Color(0xFFFFC700).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Icon(Icons.monetization_on_rounded,
                    color: Color(0xFFFFB800), size: 24),
              ),
            ),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.title,
                      style: TextStyle(
                          color: context.amoraliv.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5)),
                  SizedBox(height: 2),
                  Text(
                    '${p.coins}${p.bonusCoins > 0 ? " + ${p.bonusCoins} bonus" : ""} coins',
                    style: TextStyle(
                        color: context.amoraliv.subtle, fontSize: 13),
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
              child: ElevatedButton(
                onPressed: () => _buy(p),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
                child: Text(
                  _inr(p.priceInrPaise),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
