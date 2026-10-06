import 'dart:async';

import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/di/injector.dart';
import '../../../core/widgets/current_user_avatar.dart';
import '../../../core/widgets/tap_bounce.dart';
import '../../earnings/presentation/earnings_screen.dart';
import '../../home/presentation/home_shell.dart';
import '../../notifications/presentation/unread_notifications_provider.dart';
import '../../profile/data/profile_repository.dart';
import '../../profile/presentation/account_settings_screen.dart';
import '../../social/data/social_repository.dart';
import '../data/wallet_repository.dart';
import 'pay_in_history_tab.dart';
import 'purchase_result_screens.dart';
import 'wallet_providers.dart';

/// Opens the Coins / Wallet screen.
///
/// When called from within [HomeShell] at root level (e.g. Homepage feed),
/// it smoothly selects Tab 3 ("Coins") in the bottom navigation.
/// When called from a pushed route or outside [HomeShell], it pushes [WalletScreen]
/// onto the navigator stack so the user can easily return to their previous screen.
Future<void> openWalletScreen(BuildContext context, WidgetRef ref) async {
  ref.read(walletRefreshTickProvider.notifier).state++;
  if (!context.mounted) return;

  final inHomeShell = context.findAncestorWidgetOfExactType<HomeShell>() != null;
  if (inHomeShell && !Navigator.of(context).canPop()) {
    ref.read(homeTabIndexProvider.notifier).state = 3;
    return;
  }

  ref.read(homeTabIndexProvider.notifier).state = 3;
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const WalletScreen()),
  );
}

/// Represents an offer card on the Coins page matching the reference image.
class CoinOfferItem {
  final String id;
  final int coins;
  final String subtitle;
  final String priceDisplay;
  final int priceInrPaise;
  final String? badgeText;
  final int bonusCoins;

  CoinOfferItem({
    required this.id,
    required this.coins,
    required this.subtitle,
    required this.priceDisplay,
    required this.priceInrPaise,
    this.badgeText,
    this.bonusCoins = 0,
  });
}

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen>
    with WidgetsBindingObserver {
  WalletState? _wallet;
  List<CoinPackage> _backendPacks = [];
  bool _buying = false;
  bool _checkoutOpen = false;
  bool _settlingShown = false;
  late final Razorpay _razorpay;
  CreateOrderResult? _activeOrder;

  // Profile & Wallet state
  String _myAvatarFileId = '';
  int _coinBalance = 0;

  // The 3 Normal Offers matching the reference image
  static final List<CoinOfferItem> _normalOffers = [
    CoinOfferItem(
      id: 'pack_100',
      coins: 100,
      subtitle: '90% More',
      priceDisplay: '₹ 59.99',
      priceInrPaise: 5999,
      bonusCoins: 90,
    ),
    CoinOfferItem(
      id: 'pack_300',
      coins: 300,
      subtitle: '150% More',
      priceDisplay: '₹ 129.99',
      priceInrPaise: 12999,
      badgeText: 'BEST VALUE',
      bonusCoins: 450,
    ),
    CoinOfferItem(
      id: 'pack_500',
      coins: 500,
      subtitle: '100% More',
      priceDisplay: '₹ 249.99',
      priceInrPaise: 24999,
      bonusCoins: 500,
    ),
  ];

  // The 3 VIP Upgrade Offers matching the reference image
  static final List<CoinOfferItem> _vipOffers = [
    CoinOfferItem(
      id: 'pack_1200',
      coins: 1200,
      subtitle: '100% More',
      priceDisplay: '₹ 599.99',
      priceInrPaise: 59999,
      bonusCoins: 1200,
    ),
    CoinOfferItem(
      id: 'pack_3000',
      coins: 3000,
      subtitle: '150% More',
      priceDisplay: '₹ 1,299.99',
      priceInrPaise: 129999,
      badgeText: 'POPULAR',
      bonusCoins: 4500,
    ),
    CoinOfferItem(
      id: 'pack_5000',
      coins: 5000,
      subtitle: '100% More',
      priceDisplay: '₹ 2,499.99',
      priceInrPaise: 249999,
      bonusCoins: 5000,
    ),
  ];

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
    _hydrateMyAvatar();
    _hydrateWalletBalance();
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

  void _hydrateMyAvatar() {
    final doc = sl<ProfileRepository>().peekMine();
    if (doc != null) {
      _myAvatarFileId = (doc.data['avatarFileId'] as String?) ?? '';
    }
    unawaited(() async {
      try {
        final fresh = await sl<ProfileRepository>().loadMyProfile();
        if (fresh != null && mounted) {
          setState(() {
            _myAvatarFileId = (fresh.data['avatarFileId'] as String?) ?? '';
          });
        }
      } catch (_) {}
    }());
  }

  void _hydrateWalletBalance() {
    unawaited(() async {
      try {
        final w = await ref.read(walletRepositoryProvider).loadWallet();
        if (mounted) {
          setState(() {
            _coinBalance = w.coinBalance;
            _wallet = w;
          });
        }
      } catch (_) {}
    }());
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
    try {
      final repo = ref.read(walletRepositoryProvider);
      final results = await Future.wait([
        repo.loadWallet(),
        repo.listPackages(),
      ]);
      if (!mounted) return;
      final wallet = results[0] as WalletState;
      final packs = results[1] as List<CoinPackage>;
      setState(() {
        _wallet = wallet;
        _coinBalance = wallet.coinBalance;
        _backendPacks = packs;
      });
    } catch (_) {}
  }

  Future<void> _buyOffer(CoinOfferItem offer) async {
    if (_buying) return;
    setState(() => _buying = true);

    try {
      final repo = ref.read(walletRepositoryProvider);

      // Find matching backend package if available
      String packageId = offer.id;
      if (_backendPacks.isNotEmpty) {
        final match = _backendPacks.where((p) => p.coins == offer.coins).firstOrNull;
        if (match != null) {
          packageId = match.id;
        } else {
          packageId = _backendPacks.first.id;
        }
      }

      final results = await Future.wait<Object>([
        repo.createOrder(packageId),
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
        'description': '${offer.coins} coins offer',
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

  Future<void> _openMyProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => AccountSettingsScreen(profile: sl<ProfileRepository>().peekMine())),
    );
    if (mounted) {
      _hydrateMyAvatar();
      _hydrateWalletBalance();
    }
  }

  void _showTransactionHistorySheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DefaultTabController(
          length: 3,
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.75,
            child: Column(
              children: [
                SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.isDark ? const Color(0xFF3A3A3C) : Color(0xFFE5E5E5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                SizedBox(height: 12),
                TabBar(
                  labelColor: Color(0xFFFA22CC),
                  unselectedLabelColor: Color(0xFF7E7E7E),
                  indicatorColor: Color(0xFFFA22CC),
                  indicatorWeight: 3,
                  labelStyle: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelStyle: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                  tabs: [
                    Tab(text: 'Pay In History'),
                    Tab(text: 'Earnings'),
                    Tab(text: 'Payouts'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      PayInHistoryTab(),
                      EarningsScreen(embedded: true),
                      EarningsScreen(embedded: true, payoutsOnly: true),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showCoinOptionModal(CoinOfferItem offer) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: context.isDark ? const Color(0xFF1C1A2A) : Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          padding: EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. Drag handle pill
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.isDark ? const Color(0xFF3A3A3C) : Color(0xFF9E9E9E),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                SizedBox(height: 18),

                // 2. Selected Offer Pill Card
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: context.isDark ? const Color(0xFF252236) : Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: context.isDark ? const Color(0xFF3A3650) : Color(0xFFE5E5E5),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Gold Coin Circle
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color(0xFFFFC700),
                        ),
                        child: Center(
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Color(0xFFE5A800),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8),

                      // Coin Amount
                      Text(
                        '${offer.coins}',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                        ),
                      ),

                      SizedBox(width: 10),

                      // Bonus Pill Badge (e.g. 90% More)
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: Color(0xFFFDE8EE),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          offer.subtitle,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFFA22CC),
                          ),
                        ),
                      ),

                      Spacer(),

                      // Price (e.g. ₹59.99)
                      Text(
                        offer.priceDisplay.replaceAll(' ', ''),
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 22),

                // 3. "In-App" Header Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'In-App',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Color(0xFFFDE8EE),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        offer.subtitle,
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFFA22CC),
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 16),

                // 4. "Play market" Payment Method Row
                Row(
                  children: [
                    // Play Market Icon
                    Image.asset(
                      'assets/images/ic_play_market.png',
                      width: 44,
                      height: 44,
                      fit: BoxFit.contain,
                    ),
                    SizedBox(width: 16),
                    Text(
                      'Play market',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                      ),
                    ),
                    Spacer(),
                    // Selected Pink Radio Indicator
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Color(0xFFFA22CC),
                          width: 2.2,
                        ),
                      ),
                      child: Center(
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFFFA22CC),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 24),

                // 5. Gradient "Pay" Button
                TapBounce(
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _buyOffer(offer);
                  },
                  child: Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFFA22CC),
                          Color(0xFF936CE0),
                          Color(0xFF34ACEA),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0xFFFA22CC).withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Pay',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 12),

                // 6. "Taxes/ Fees ⓘ" Footer
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Taxes/ Fees ',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF8E8E93),
                      ),
                    ),
                    Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: Color(0xFF8E8E93),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Re-hydrate balance when wallet refresh tick fires
    ref.listen<int>(walletRefreshTickProvider, (_, _) => _hydrateWalletBalance());

    final avatarUrl = _myAvatarFileId.isNotEmpty
        ? (sl.isRegistered<SocialRepository>()
            ? sl<SocialRepository>().avatarUrl(_myAvatarFileId)
            : null)
        : null;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: context.isDark ? Brightness.light : Brightness.dark,
          statusBarBrightness: context.isDark ? Brightness.dark : Brightness.light,
          systemStatusBarContrastEnforced: false,
        ),
        child: SafeArea(
          top: true,
          bottom: false,
          child: Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Bar: User Avatar & Coin Balance Pill [🟡 0 +]
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                    child: _buildTopBar(avatarUrl),
                  ),

                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _refresh,
                      color: const Color(0xFFFA22CC),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          const SizedBox(height: 12),

                          // "Best Offers" Title Row with (⏱) x1
                          _buildBestOffersHeader(),

                          const SizedBox(height: 18),

                          // "Normal" Section Header
                          Text(
                            'Normal',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: context.isDark ? Colors.white : const Color(0xFF1E1E1E),
                              letterSpacing: -0.2,
                            ),
                          ),

                          const SizedBox(height: 12),

                          // 3 Normal Offer Cards
                          _buildOfferCardsRow(_normalOffers),

                          const SizedBox(height: 24),

                          // "VIP Upgrade Offer" Section Header
                          Text(
                            'VIP Upgrade Offer',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: context.isDark ? Colors.white : const Color(0xFF1E1E1E),
                              letterSpacing: -0.2,
                            ),
                          ),

                          const SizedBox(height: 12),

                          // 3 VIP Upgrade Offer Cards
                          _buildOfferCardsRow(_vipOffers),

                          const SizedBox(height: 80),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              // Purchasing / Order creation indicator
              if (_buying)
                Positioned.fill(
                  child: Container(
                    color: context.amoraliv.ink.withValues(alpha: 0.35),
                    child: Center(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 28, vertical: 22),
                        decoration: BoxDecoration(
                          color: context.isDark ? const Color(0xFF1C1A2A) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: context.amoraliv.ink.withValues(alpha: 0.15),
                              blurRadius: 16,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 32,
                              height: 32,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    Color(0xFFFA22CC)),
                              ),
                            ),
                            SizedBox(height: 16),
                            Text(
                              'Opening checkout...',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Top Bar with User Avatar on left and Coin capsule pill [🟡 0 +]
  Widget _buildTopBar(String? avatarUrl) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          if (Navigator.canPop(context)) ...[
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: context.isDark ? Colors.white : const Color(0xFF1E1E1E),
                size: 20,
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 8),
          ],

          // 1. User profile avatar (tapping opens Profile screen)
          CurrentUserAvatar(onTap: _openMyProfile),

          const SizedBox(width: 8),

          // 2. Coin Balance Capsule Pill [🟡 0 +]
          TapBounce(
            onTap: _refresh,
            child: Container(
              height: 34,
              padding: const EdgeInsets.fromLTRB(5, 3, 4, 3),
              decoration: BoxDecoration(
                color: context.isDark ? const Color(0xFF2C2C2E) : const Color(0xFFF1F2F6),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Gold Coin Circle
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xFFFFC700),
                    ),
                    child: Center(
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: const Color(0xFFE5A800), width: 1.5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$_coinBalance',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: context.isDark ? Colors.white : const Color(0xFF1E1E1E),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Pink plus button
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                    ),
                    child: const Center(
                      child: Icon(Icons.add_rounded,
                          color: Colors.white, size: 15),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// "Best Offers" Title Row with (⏱) x1 on right side
  Widget _buildBestOffersHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Best Offers',
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
            letterSpacing: -0.2,
          ),
        ),

        // Clock / Timer multiplier (⏱) x1 (tappable for history)
        TapBounce(
          onTap: _showTransactionHistorySheet,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 19,
                  color: context.isDark ? Colors.white : Color(0xFF222222),
                ),
                SizedBox(width: 4),
                Text(
                  'x1',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF8E8E93),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 3-column row of offer cards matching the reference image layout
  Widget _buildOfferCardsRow(List<CoinOfferItem> offers) {
    return Row(
      children: [
        for (int i = 0; i < offers.length; i++) ...[
          if (i > 0) SizedBox(width: 8),
          Expanded(child: _buildOfferCard(offers[i])),
        ],
      ],
    );
  }

  /// Individual Offer Card with coin amount, percentage, stacked coins graphic, badge, and price button
  Widget _buildOfferCard(CoinOfferItem offer) {
    return TapBounce(
      onTap: () => _showCoinOptionModal(offer),
      child: Container(
        decoration: BoxDecoration(
          color: context.isDark ? const Color(0xFF1C1A2A) : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: context.isDark ? const Color(0xFF2A2740) : Color(0xFFDCDCDC),
            width: 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(height: 14),

                // Coin icon + Coin Amount (e.g. 🟡 100)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFFFC700),
                      ),
                    ),
                    SizedBox(width: 5),
                    Text(
                      '${offer.coins}',
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: context.isDark ? Colors.white : Color(0xFF1A1A1A),
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 4),

                // Subtitle (e.g. 90% More)
                Text(
                  offer.subtitle,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: context.isDark ? const Color(0xFFB0B0B5) : Color(0xFF2C2C2C),
                  ),
                ),

                SizedBox(height: 10),

                // 3 Stacked Coins graphic with sparkle stars
                Image.asset(
                  'assets/images/coin_stack_offer.png',
                  height: 56,
                  fit: BoxFit.contain,
                ),

                SizedBox(height: 12),

                // Bottom price button strip (e.g. ₹ 59.99)
                Container(
                  width: double.infinity,
                  height: 38,
                  decoration: BoxDecoration(
                    color: context.isDark ? const Color(0xFF2C2C2E) : Color(0xFFD6D6D6),
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(9)),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    offer.priceDisplay,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: context.isDark ? Colors.white : Color(0xFF1E1E1E),
                    ),
                  ),
                ),
              ],
            ),

            // Top-Right Badge (e.g. "BEST VALUE" or "POPULAR")
            if (offer.badgeText != null)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Color(0xFFFDCB18),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(7),
                      topRight: Radius.circular(9),
                    ),
                  ),
                  child: Text(
                    offer.badgeText!,
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
