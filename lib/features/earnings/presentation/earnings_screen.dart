import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../../auth/presentation/kyc_step_screen.dart';
import '../../wallet/presentation/wallet_providers.dart';
import '../data/earnings_repository.dart';
import 'payout_sheet.dart';

final _repoProvider =
    Provider<EarningsRepository>((_) => sl<EarningsRepository>());

class EarningsScreen extends ConsumerStatefulWidget {
  /// When true, hides the local AppBar (parent provides chrome, e.g. Wallet tabs).
  final bool embedded;
  final bool payoutsOnly;
  final String title;
  final String subtitle;
  final String withdrawLabel;

  const EarningsScreen({
    super.key,
    this.embedded = false,
    this.payoutsOnly = false,
    this.title = 'Earnings',
    this.subtitle =
        'Coins earned from gifts and chats. Complete KYC to withdraw to UPI or bank.',
    this.withdrawLabel = 'Withdraw earnings',
  });

  @override
  ConsumerState<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends ConsumerState<EarningsScreen>
    with WidgetsBindingObserver {
  EarningsSummary? _summary;
  List<PayoutRequest> _payouts = [];
  List<PayoutMethod> _methods = [];
  bool _loading = true;
  bool _submitting = false;
  String? _loadError;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refresh(showSpinner: false));
    }
  }

  Future<void> _refresh({bool showSpinner = true}) async {
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    } else if (mounted) {
      setState(() => _loadError = null);
    }
    try {
      final r = ref.read(_repoProvider);
      final boot = await r.bootstrap();
      if (!mounted) return;
      setState(() {
        _summary = boot.summary;
        _payouts = boot.payouts;
        _methods = boot.methods;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _loadError = 'Could not load earnings. Pull to retry.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openKyc() async {
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (routeContext) => KycStepScreen(
          showBack: true,
          fromWallet: true,
          onFinished: () {
            Navigator.of(routeContext).pop(true);
          },
        ),
      ),
    );
    if (done == true && mounted) {
      await _refresh(showSpinner: false);
    }
  }

  Future<bool> _ensureKycApproved() async {
    final s = _summary;
    if (s == null) return false;
    if (s.kycApproved) return true;
    if (s.kycPendingReview) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'KYC is under review. You can withdraw once it is approved.',
          ),
        ),
      );
      return false;
    }
    await _openKyc();
    return _summary?.kycApproved == true;
  }

  Future<void> _requestPayout({PayoutMethod? method}) async {
    if (_summary == null) return;
    if (!await _ensureKycApproved()) return;
    if (!mounted) return;
    if (_summary!.earningsCoins < _summary!.payoutMinCoins) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'You need at least ${_summary!.payoutMinCoins} coins to withdraw.',
          ),
        ),
      );
      return;
    }
    final submit = await showModalBottomSheet<PayoutSubmit>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PayoutSheet(
        maxCoins: _summary!.earningsCoins,
        inrPaisePerCoin: _summary!.inrPaisePerCoin,
        tdsPct: _summary!.tdsPct,
        methods: _methods,
        initialMethod: method,
      ),
    );
    if (submit == null) return;
    setState(() => _submitting = true);
    try {
      final result = await ref.read(_repoProvider).requestPayout(
            coins: submit.coins,
            methodId: submit.methodId,
            upi: submit.upi,
            accountNumber: submit.accountNumber,
            ifsc: submit.ifsc,
            beneficiaryName: submit.beneficiaryName,
            verifiedName: submit.verifiedName,
            alreadyVerified: submit.alreadyVerified,
            saveMethod: submit.saveMethod,
          );
      if (mounted) {
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => _PayoutSuccessDialog(result: result),
        );
      }
      await _refresh();
    } catch (e) {
      if (mounted) {
        final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), duration: Duration(seconds: 6)),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _deleteMethod(PayoutMethod m) async {
    final vox = context.amoraliv;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: vox.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Remove saved details?',
            style: TextStyle(color: vox.ink, fontWeight: FontWeight.w900)),
        content: Text(m.subtitle, style: TextStyle(color: vox.subtle)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: vox.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Remove',
                style: TextStyle(
                    color: AppColors.brandPink, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(_repoProvider).deleteMethod(m.id);
      _refresh();
    } catch (e) {
      if (mounted) {
        final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(msg)));
      }
    }
  }

  String _inr(int paise) => '₹${(paise / 100).toStringAsFixed(2)}';

  String _formatWhen(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    final sameDay = local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    if (sameDay) return 'Today · $hh:$mm';
    final yday = now.subtract(Duration(days: 1));
    final isYday = local.year == yday.year &&
        local.month == yday.month &&
        local.day == yday.day;
    if (isYday) return 'Yesterday · $hh:$mm';
    return '${local.day}/${local.month}/${local.year} · $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(walletRefreshTickProvider, (prev, next) {
      if (prev == next) return;
      unawaited(_refresh(showSpinner: _summary == null));
    });

    final vox = context.amoraliv;
    final scaffold = Theme.of(context).scaffoldBackgroundColor;
    final pane = widget.payoutsOnly
        ? _payoutHistoryOnly()
        : _earningsBody(includePayoutHistory: !widget.embedded);

    return Scaffold(
      backgroundColor: scaffold,
      appBar: widget.embedded
          ? null
          : AppBar(
              backgroundColor: Color(0xFFFA22CC),
              elevation: 0,
              scrolledUnderElevation: 0,
              surfaceTintColor: Colors.transparent,
              shadowColor: Colors.transparent,
              centerTitle: true,
              systemOverlayStyle: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
                statusBarBrightness: Brightness.dark,
                systemStatusBarContrastEnforced: false,
              ),
              leading: IconButton(
                icon: Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white, size: 20),
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).pop(),
              ),
              title: Text(
                widget.title,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  letterSpacing: -0.2,
                ),
              ),
            ),
      body: Stack(
        children: [
          SafeArea(
            top: false,
            child: pane,
          ),
          if (_submitting) _submittingOverlay(vox),
        ],
      ),
    );
  }

  Widget _submittingOverlay(AmoraLivColors vox) {
    return Positioned.fill(
      child: ColoredBox(
        color: context.amoraliv.ink.withValues(alpha: 0.35),
        child: Center(
          child: Container(
            margin: EdgeInsets.symmetric(horizontal: 40),
            padding: EdgeInsets.fromLTRB(24, 22, 24, 22),
            decoration: BoxDecoration(
              color: vox.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: vox.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    color: AppColors.brandTeal,
                  ),
                ),
                SizedBox(height: 14),
                Text(
                  'Processing payout…',
                  style: TextStyle(
                    color: vox.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Sending net amount after TDS',
                  style: TextStyle(
                    color: vox.muted,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _earningsBody({required bool includePayoutHistory}) {
    final vox = context.amoraliv;
    final s = _summary;
    final enoughCoins =
        (s?.earningsCoins ?? 0) >= (s?.payoutMinCoins ?? 0);
    final kycOk = s?.kycApproved == true;
    final kycPending = s?.kycPendingReview == true;
    if (_loading && _summary == null) {
      return AmoraLivEarningsShimmer();
    }
    return RefreshIndicator(
      color: AppColors.brandTeal,
      onRefresh: _refresh,
      child: ListView(
        physics: AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          widget.embedded ? 8 : 4,
          20,
          36,
        ),
        children: [
          Text(
            widget.subtitle,
            style: TextStyle(
              color: vox.subtle,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
          if ((_summary?.tdsPct ?? 0) > 0) ...[
            SizedBox(height: 8),
            Text(
              'Withdrawals deduct ${_summary!.tdsPct}% TDS. Only the net amount is paid out.',
              style: TextStyle(
                color: vox.muted,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          SizedBox(height: 18),
          _balanceCard(),
          SizedBox(height: 14),
          _kycStatusCard(),
          SizedBox(height: 14),
          AmoraLivPillButton(
            label: kycPending
                ? 'KYC under review'
                : kycOk
                    ? widget.withdrawLabel
                    : (s?.kycRejected == true
                        ? 'Resubmit KYC to withdraw'
                        : 'Complete KYC to withdraw'),
            icon: kycOk ? LucideIcons.banknote : LucideIcons.shieldCheck,
            color: kycPending
                ? vox.muted.withValues(alpha: 0.55)
                : (kycOk
                    ? (enoughCoins
                        ? AppColors.brandTeal
                        : vox.muted.withValues(alpha: 0.55))
                    : AppColors.brandPrimary),
            onPressed: kycPending
                ? null
                : kycOk
                    ? (enoughCoins ? () => _requestPayout() : null)
                    : () => unawaited(_openKyc()),
          ),
          if (kycPending) ...[
            SizedBox(height: 8),
            Text(
              'We’ll notify you when verification is approved.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: vox.muted,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (!kycOk) ...[
            SizedBox(height: 8),
            Text(
              'Identity verification is required before withdrawals.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: vox.muted,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ] else if (!enoughCoins && _summary != null) ...[
            SizedBox(height: 8),
            Text(
              'Minimum withdraw: ${_summary!.payoutMinCoins} coins',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: vox.muted,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (_methods.isNotEmpty) ...[
            SizedBox(height: 28),
            _sectionHeader(
              icon: LucideIcons.walletCards,
              title: 'Saved details',
              subtitle: 'Tap to withdraw with saved UPI or bank.',
            ),
            SizedBox(height: 12),
            ..._methods.map(_methodTile),
          ],
          if (includePayoutHistory) ...[
            SizedBox(height: 28),
            _sectionHeader(
              icon: LucideIcons.history,
              title: 'Payout history',
              subtitle: _payouts.isEmpty
                  ? 'Your withdrawals will show up here.'
                  : '${_payouts.length} recent ${_payouts.length == 1 ? 'payout' : 'payouts'}',
            ),
            SizedBox(height: 12),
            ..._payoutHistoryChildren(),
          ],
        ],
      ),
    );
  }

  Widget _payoutHistoryOnly() {
    if (_loading && _summary == null) {
      return AmoraLivTxnShimmer();
    }
    return RefreshIndicator(
      color: AppColors.brandTeal,
      onRefresh: _refresh,
      child: ListView(
        physics: AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(20, 8, 20, 36),
        children: [
          _sectionHeader(
            icon: LucideIcons.history,
            title: 'Payout history',
            subtitle: _payouts.isEmpty
                ? 'Your withdrawals will show up here with TDS breakdown.'
                : '${_payouts.length} recent ${_payouts.length == 1 ? 'payout' : 'payouts'}',
          ),
          SizedBox(height: 12),
          ..._payoutHistoryChildren(),
        ],
      ),
    );
  }

  List<Widget> _payoutHistoryChildren() {
    if (_loadError != null && _payouts.isEmpty) {
      return [
        _historyEmpty(
          icon: LucideIcons.circleAlert,
          title: _loadError!,
          color: AppColors.brandPink,
        ),
      ];
    }
    if (_payouts.isEmpty) {
      return [
        _historyEmpty(
          icon: LucideIcons.inbox,
          title: 'No payouts yet',
          color: AppColors.brandIndigo,
        ),
      ];
    }
    return _payouts.map(_payoutRow).toList();
  }

  Widget _sectionHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final vox = context.amoraliv;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(icon, size: 18, color: vox.ink),
          SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              color: vox.ink,
              fontSize: 18,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
            ),
          ),
        ]),
        SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: vox.muted,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _historyEmpty({
    required IconData icon,
    required String title,
    required Color color,
  }) {
    final vox = context.amoraliv;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, 18, 16, 18),
      decoration: BoxDecoration(
        color: vox.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: vox.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: color, size: 18),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: vox.subtle,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _methodTile(PayoutMethod m) {
    final vox = context.amoraliv;
    final isUpi = m.type == 'upi';
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: AmoraLivCard(
        padding: EdgeInsets.fromLTRB(12, 10, 6, 10),
        onTap: () => _requestPayout(method: m),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.brandTeal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(
                isUpi ? LucideIcons.smartphone : LucideIcons.landmark,
                color: AppColors.brandTeal,
                size: 18,
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isUpi ? 'UPI' : 'Bank',
                    style: TextStyle(
                      color: vox.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    m.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: vox.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove',
              onPressed: () => _deleteMethod(m),
              icon: Icon(LucideIcons.trash2, size: 16, color: vox.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kycStatusCard() {
    final vox = context.amoraliv;
    final s = _summary;
    final approved = s?.kycApproved == true;
    final pending = s?.kycPendingReview == true;
    final rejected = s?.kycRejected == true;
    final Color tone = approved
        ? AppColors.brandTeal
        : pending
            ? AppColors.brandAccent
            : rejected
                ? Colors.redAccent
                : AppColors.brandPrimary;
    final String title = approved
        ? 'KYC verified'
        : pending
            ? 'KYC under review'
            : rejected
                ? 'KYC rejected'
                : 'KYC required';
    final String body = approved
        ? 'Identity verified. You can withdraw to UPI or bank.'
        : pending
            ? 'Documents submitted. Withdrawals unlock after approval.'
            : rejected
                ? 'Please resubmit your documents to withdraw.'
                : 'Complete KYC once to withdraw earnings or unused coins.';
    return AmoraLivCard(
      padding: EdgeInsets.fromLTRB(14, 12, 14, 12),
      onTap: approved || pending ? null : () => unawaited(_openKyc()),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(LucideIcons.shieldCheck, color: tone, size: 18),
          ),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: vox.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  body,
                  style: TextStyle(
                    color: vox.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _balanceCard() {
    final coins = _summary?.earningsCoins ?? 0;
    final paise = coins * (_summary?.inrPaisePerCoin ?? 0);
    return Container(
      padding: EdgeInsets.fromLTRB(22, 22, 22, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          AppStyles.glowShadow(Color(0xFF14B8A6), blur: 22, alpha: 0.28)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(LucideIcons.trendingUp,
                  color: Colors.white, size: 20),
            ),
            SizedBox(width: 12),
            Text(
              'Available balance',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ]),
          SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(
              '$coins',
              style: TextStyle(
                color: Colors.white,
                fontSize: 42,
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
              ),
            ),
            SizedBox(width: 6),
            Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text(
                'coins',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ]),
          SizedBox(height: 4),
          Text(
            '≈ ${_inr(paise)}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _payoutRow(PayoutRequest p) {
    final vox = context.amoraliv;
    final color = _statusColor(p.status);
    final icon = _statusIcon(p.status);
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Container(
        padding: EdgeInsets.fromLTRB(14, 13, 14, 13),
        decoration: BoxDecoration(
          color: vox.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: vox.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: context.isDark ? 0.18 : 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: color, size: 20),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${p.coins} coins',
                          style: TextStyle(
                            color: vox.ink,
                            fontWeight: FontWeight.w900,
                            fontSize: 15.5,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      Text(
                        _inr(p.netAmountInrPaise),
                        style: TextStyle(
                          color: vox.ink,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4),
                  Text(
                    _formatWhen(p.createdAt),
                    style: TextStyle(
                      color: vox.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (p.tdsPct > 0) ...[
                    SizedBox(height: 4),
                    Text(
                      'Gross ${_inr(p.grossAmountInrPaise)} · TDS ${p.tdsPct}% (−${_inr(p.tdsAmountInrPaise)}) · Net ${_inr(p.netAmountInrPaise)}',
                      style: TextStyle(
                        color: vox.subtle,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                  ],
                  if (p.destination.isNotEmpty) ...[
                    SizedBox(height: 4),
                    Text(
                      p.destination,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: vox.subtle,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  SizedBox(height: 8),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color:
                          color.withValues(alpha: context.isDark ? 0.18 : 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      p.statusLabel,
                      style: TextStyle(
                        color: color,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _statusIcon(String s) {
    switch (s) {
      case 'paid':
        return LucideIcons.circleCheck;
      case 'approved':
        return LucideIcons.badgeCheck;
      case 'pending':
        return LucideIcons.loader;
      case 'failed':
      case 'cancelled':
        return LucideIcons.circleX;
      default:
        return LucideIcons.banknote;
    }
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'paid':
        return Color(0xFF10B981);
      case 'approved':
        return Color(0xFF10B981);
      case 'processing':
      case 'pending':
        return Color(0xFF51A2ED);
      case 'rejected':
      case 'failed':
      case 'cancelled':
        return Color(0xFFEF4444);
      default:
        return context.amoraliv.muted;
    }
  }
}

class _PayoutSuccessDialog extends StatelessWidget {
  final PayoutResult result;
  const _PayoutSuccessDialog({required this.result});

  String _fmt(int paise) => '₹${(paise / 100).toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final paid = result.payoutStatus == 'paid';
    final net = _fmt(result.netAmountInrPaise);
    return Dialog(
      backgroundColor: vox.card,
      insetPadding: EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: EdgeInsets.fromLTRB(22, 26, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.brandTeal
                    .withValues(alpha: context.isDark ? 0.18 : 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.circleCheck,
                color: AppColors.brandTeal,
                size: 32,
              ),
            ),
            SizedBox(height: 16),
            Text(
              paid ? 'Payout completed' : 'Payout approved',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: vox.ink,
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.3,
              ),
            ),
            SizedBox(height: 8),
            Text(
              paid
                  ? '$net has been paid to your account after TDS.'
                  : '$net was auto-approved and sent via RazorpayX after TDS.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: vox.subtle,
                fontSize: 14,
                height: 1.4,
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: vox.inputFill,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: vox.border),
              ),
              child: Column(
                children: [
                  _kv(vox, 'Coins', '${result.coins}'),
                  if (result.tdsPct > 0) ...[
                    SizedBox(height: 8),
                    _kv(vox, 'Gross', _fmt(result.grossAmountInrPaise)),
                    SizedBox(height: 8),
                    _kv(
                      vox,
                      'TDS ${result.tdsPct}%',
                      '−${_fmt(result.tdsAmountInrPaise)}',
                    ),
                  ],
                  SizedBox(height: 8),
                  _kv(vox, 'Net paid', net),
                  if (result.destination.isNotEmpty) ...[
                    SizedBox(height: 8),
                    _kv(vox, 'To', result.destination),
                  ],
                  SizedBox(height: 8),
                  _kv(
                    vox,
                    'Status',
                    paid ? 'Paid' : 'Approved',
                    valueColor: Color(0xFF10B981),
                  ),
                ],
              ),
            ),
            SizedBox(height: 18),
            Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                gradient: AppStyles.buttonGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  AppStyles.glowShadow(const Color(0xFFFA22CC), blur: 12, alpha: 0.3),
                ],
              ),
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Done',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kv(AmoraLivColors vox, String k, String v, {Color? valueColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 58,
          child: Text(
            k,
            style: TextStyle(
              color: vox.muted,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: Text(
            v,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: valueColor ?? vox.ink,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
