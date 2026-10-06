import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/di/injector.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amoraliv_widgets.dart';
import '../data/earnings_repository.dart';

final _repoProvider =
    Provider<EarningsRepository>((_) => sl<EarningsRepository>());

class PayoutSubmit {
  final int coins;
  final String? methodId;
  final String? upi;
  final String? accountNumber;
  final String? ifsc;
  final String? beneficiaryName;
  final String? verifiedName;
  final bool alreadyVerified;
  final bool saveMethod;

  PayoutSubmit({
    required this.coins,
    this.methodId,
    this.upi,
    this.accountNumber,
    this.ifsc,
    this.beneficiaryName,
    this.verifiedName,
    this.alreadyVerified = false,
    this.saveMethod = true,
  });
}

class PayoutSheet extends ConsumerStatefulWidget {
  final int maxCoins;
  final int inrPaisePerCoin;
  final int tdsPct;
  final List<PayoutMethod> methods;
  final PayoutMethod? initialMethod;

  const PayoutSheet({
    super.key,
    required this.maxCoins,
    required this.inrPaisePerCoin,
    this.tdsPct = 5,
    required this.methods,
    this.initialMethod,
  });

  @override
  ConsumerState<PayoutSheet> createState() => _PayoutSheetState();
}

class _PayoutSheetState extends ConsumerState<PayoutSheet> {
  final _coins = TextEditingController();
  final _upi = TextEditingController();
  final _account = TextEditingController();
  final _ifsc = TextEditingController();
  final _bankName = TextEditingController();
  int _mode = 0; // 0 = UPI, 1 = Bank
  String? _selectedMethodId;
  bool _saveMethod = true;
  bool _validating = false;
  bool _upiVerified = false;
  String? _fetchedUpiName;
  String _verifiedUpi = '';

  @override
  void initState() {
    super.initState();
    final initial = widget.initialMethod;
    if (initial != null) {
      _selectedMethodId = initial.id;
      _mode = initial.type == 'bank' ? 1 : 0;
    }
  }

  @override
  void dispose() {
    _coins.dispose();
    _upi.dispose();
    _account.dispose();
    _ifsc.dispose();
    _bankName.dispose();
    super.dispose();
  }

  String _inr(int paise) => '₹${(paise / 100).toStringAsFixed(2)}';

  int get _coinsValue => int.tryParse(_coins.text) ?? 0;
  int get _grossPaise => _coinsValue * widget.inrPaisePerCoin;
  int get _tdsPaise => (_grossPaise * widget.tdsPct) ~/ 100;
  int get _netPaise => _grossPaise - _tdsPaise;

  List<PayoutMethod> get _filteredMethods => widget.methods
      .where((m) => _mode == 0 ? m.type == 'upi' : m.type == 'bank')
      .toList();

  bool get _canVerifyUpi {
    final upi = _upi.text.trim();
    return upi.contains('@') && !_validating && !_upiVerified;
  }

  Future<void> _verifyUpi() async {
    final upi = _upi.text.trim();
    if (!upi.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enter a valid UPI ID first.')),
      );
      return;
    }
    setState(() {
      _validating = true;
      _fetchedUpiName = null;
      _upiVerified = false;
      _verifiedUpi = '';
    });
    try {
      final r = await ref.read(_repoProvider).validateUpi(upi);
      if (!mounted) return;
      setState(() {
        _upi.text = r.upi;
        _verifiedUpi = r.upi;
        // Only show RazorpayX registered name — never a profile fallback.
        _fetchedUpiName = r.nameAvailable ? r.verifiedName : null;
        _upiVerified = true;
        _selectedMethodId = null;
      });
      if (!r.nameAvailable && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'UPI is valid. Bank did not return a registered name (common in test mode).',
            ),
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _fetchedUpiName = null;
        _upiVerified = false;
        _verifiedUpi = '';
      });
      final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), duration: Duration(seconds: 6)),
      );
    } finally {
      if (mounted) setState(() => _validating = false);
    }
  }

  void _onUpiChanged(String _) {
    setState(() {
      _upiVerified = false;
      _fetchedUpiName = null;
      _verifiedUpi = '';
      _selectedMethodId = null;
    });
  }

  void _submit() {
    final coins = int.tryParse(_coins.text) ?? 0;
    if (coins <= 0 || coins > widget.maxCoins) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Enter a valid coin amount.')),
      );
      return;
    }

    if (_selectedMethodId != null) {
      Navigator.pop(
        context,
        PayoutSubmit(coins: coins, methodId: _selectedMethodId),
      );
      return;
    }

    if (_mode == 0) {
      final upi = _upi.text.trim().toLowerCase();
      if (!_upiVerified || upi != _verifiedUpi) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Verify the UPI ID before submitting your request.'),
          ),
        );
        return;
      }
      Navigator.pop(
        context,
        PayoutSubmit(
          coins: coins,
          upi: upi,
          verifiedName: _fetchedUpiName,
          alreadyVerified: true,
          saveMethod: _saveMethod,
        ),
      );
      return;
    }

    final account = _account.text.replaceAll(RegExp(r'\s+'), '');
    final ifsc = _ifsc.text.trim().toUpperCase();
    final name = _bankName.text.trim();
    if (account.length < 6 || ifsc.length < 11 || name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Enter account holder name, account number, and IFSC.'),
        ),
      );
      return;
    }
    Navigator.pop(
      context,
      PayoutSubmit(
        coins: coins,
        accountNumber: account,
        ifsc: ifsc,
        beneficiaryName: name,
        saveMethod: _saveMethod,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vox = context.amoraliv;
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final methods = _filteredMethods;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: BoxDecoration(
          color: vox.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: vox.border)),
        ),
        padding: EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  margin: EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: vox.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Text(
                'Withdraw earnings',
                style: TextStyle(
                  color: vox.ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Available · ${widget.maxCoins} coins · paid automatically via RazorpayX',
                style: TextStyle(
                  color: vox.subtle,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
              ),
              SizedBox(height: 18),
              _label('Coins to withdraw', vox),
              SizedBox(height: 6),
              TextField(
                controller: _coins,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
                style: TextStyle(color: vox.ink),
                decoration: InputDecoration(
                  hintText: 'e.g. 500',
                  hintStyle: TextStyle(color: vox.muted),
                  filled: true,
                  fillColor: vox.inputFill,
                ),
              ),
              if (_coins.text.isNotEmpty) ...[
                Padding(
                  padding: EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    'Gross ${_inr(_grossPaise)} · TDS ${widget.tdsPct}% (−${_inr(_tdsPaise)})',
                    style: TextStyle(
                      color: vox.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: 4, left: 4),
                  child: Text(
                    'You receive ${_inr(_netPaise)}',
                    style: TextStyle(
                      color: AppColors.brandTeal,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
              SizedBox(height: 18),
              _modeToggle(vox),
              SizedBox(height: 14),
              if (methods.isNotEmpty) ...[
                _label('Saved ${_mode == 0 ? 'UPI' : 'bank'} details', vox),
                SizedBox(height: 8),
                ...methods.map((m) {
                  final selected = _selectedMethodId == m.id;
                  return Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () => setState(() {
                        _selectedMethodId = selected ? null : m.id;
                        // Clear new-entry verification when picking saved.
                        _upiVerified = false;
                        _fetchedUpiName = null;
                      }),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.brandTeal.withValues(alpha: 0.10)
                              : vox.inputFill,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color:
                                selected ? AppColors.brandTeal : vox.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected
                                  ? LucideIcons.circleCheck
                                  : LucideIcons.circle,
                              size: 18,
                              color: selected
                                  ? AppColors.brandTeal
                                  : vox.muted,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.type == 'upi' ? 'UPI' : 'Bank',
                                    style: TextStyle(
                                      color: vox.ink,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    m.subtitle,
                                    style: TextStyle(
                                      color: vox.muted,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                SizedBox(height: 6),
                Text(
                  'Or enter new details below',
                  style: TextStyle(
                    color: vox.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 10),
              ],
              if (_selectedMethodId == null) ...[
                if (_mode == 0) ...[
                  _label('UPI ID', vox),
                  SizedBox(height: 6),
                  TextField(
                    controller: _upi,
                    style: TextStyle(color: vox.ink),
                    onChanged: _onUpiChanged,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: 'yourname@bank',
                      hintStyle: TextStyle(color: vox.muted),
                      filled: true,
                      fillColor: vox.inputFill,
                      // Tick only after a successful verify — never while typing.
                      suffixIcon: _upiVerified
                          ? Icon(
                              LucideIcons.circleCheck,
                              color: AppColors.brandTeal,
                              size: 20,
                            )
                          : null,
                    ),
                  ),
                  SizedBox(height: 10),
                  SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: _canVerifyUpi ? _verifyUpi : null,
                      icon: _validating
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.brandTeal
                                    .withValues(alpha: 0.9),
                              ),
                            )
                          : Icon(LucideIcons.badgeCheck, size: 18),
                      label: Text(
                        _validating ? 'Verifying…' : 'Verify UPI',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _canVerifyUpi || _validating
                              ? AppColors.brandTeal
                              : vox.muted,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.brandTeal,
                        backgroundColor: vox.inputFill,
                        side: BorderSide(
                          color: _canVerifyUpi || _validating
                              ? AppColors.brandTeal
                              : vox.border,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  if (_upiVerified) ...[
                    SizedBox(height: 12),
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.brandTeal.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.brandTeal.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(LucideIcons.userRound,
                              size: 18, color: AppColors.brandTeal),
                          SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _fetchedUpiName != null &&
                                          _fetchedUpiName!.isNotEmpty
                                      ? 'Name on UPI (RazorpayX)'
                                      : 'UPI verified',
                                  style: TextStyle(
                                    color: vox.muted,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  _fetchedUpiName != null &&
                                          _fetchedUpiName!.isNotEmpty
                                      ? _fetchedUpiName!
                                      : 'Bank did not return a registered name',
                                  style: TextStyle(
                                    color: AppColors.brandTeal,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    SizedBox(height: 8),
                    Text(
                      'Tap Verify UPI to check this ID with RazorpayX.',
                      style: TextStyle(
                        color: vox.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ] else ...[
                  _label('Account holder name', vox),
                  SizedBox(height: 6),
                  TextField(
                    controller: _bankName,
                    textCapitalization: TextCapitalization.words,
                    style: TextStyle(color: vox.ink),
                    onChanged: (_) => setState(() => _selectedMethodId = null),
                    decoration: InputDecoration(
                      hintText: 'Name as per bank account',
                      hintStyle: TextStyle(color: vox.muted),
                      filled: true,
                      fillColor: vox.inputFill,
                    ),
                  ),
                  SizedBox(height: 12),
                  _label('Account number', vox),
                  SizedBox(height: 6),
                  TextField(
                    controller: _account,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TextStyle(color: vox.ink),
                    decoration: InputDecoration(
                      hintText: '123456789012',
                      hintStyle: TextStyle(color: vox.muted),
                      filled: true,
                      fillColor: vox.inputFill,
                    ),
                  ),
                  SizedBox(height: 12),
                  _label('IFSC', vox),
                  SizedBox(height: 6),
                  TextField(
                    controller: _ifsc,
                    textCapitalization: TextCapitalization.characters,
                    style: TextStyle(color: vox.ink),
                    decoration: InputDecoration(
                      hintText: 'HDFC0000001',
                      hintStyle: TextStyle(color: vox.muted),
                      filled: true,
                      fillColor: vox.inputFill,
                    ),
                  ),
                ],
                SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: _saveMethod,
                  onChanged: (v) => setState(() => _saveMethod = v),
                  title: Text(
                    'Save these details for next time',
                    style: TextStyle(
                      color: vox.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  activeThumbColor: AppColors.brandTeal,
                ),
              ],
              SizedBox(height: 16),
              AmoraLivPillButton(
                label: 'Withdraw now',
                icon: LucideIcons.banknote,
                color: AppColors.brandTeal,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeToggle(AmoraLivColors vox) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: vox.inputFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: vox.border),
      ),
      child: Row(
        children: List.generate(2, (i) {
          final active = _mode == i;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.all(4),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => setState(() {
                    _mode = i;
                    _selectedMethodId = null;
                    _upiVerified = false;
                    _fetchedUpiName = null;
                    _verifiedUpi = '';
                  }),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: active
                          ? (isDark
                              ? AppColors.brandTeal.withValues(alpha: 0.18)
                              : Colors.white)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: active
                          ? Border.all(
                              color: AppColors.brandTeal
                                  .withValues(alpha: isDark ? 0.55 : 0.35),
                            )
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          i == 0
                              ? LucideIcons.smartphone
                              : LucideIcons.landmark,
                          size: 16,
                          color: active ? AppColors.brandTeal : vox.muted,
                        ),
                        SizedBox(width: 6),
                        Text(
                          i == 0 ? 'UPI' : 'Bank',
                          style: TextStyle(
                            color: active ? vox.ink : vox.muted,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _label(String text, AmoraLivColors vox) {
    return Padding(
      padding: EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          color: vox.muted,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
