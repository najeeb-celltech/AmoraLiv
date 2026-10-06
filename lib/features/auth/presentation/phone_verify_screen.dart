import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/auth_errors.dart';
import 'auth_providers.dart';
import 'live_auth_widgets.dart';
import 'live_stage_shell.dart';
import 'otp_boxes.dart';

class PhoneVerifyScreen extends ConsumerStatefulWidget {
  final VoidCallback onVerified;
  final VoidCallback onChangeNumber;

  const PhoneVerifyScreen({
    super.key,
    required this.onVerified,
    required this.onChangeNumber,
  });

  @override
  ConsumerState<PhoneVerifyScreen> createState() => _PhoneVerifyScreenState();
}

class _PhoneVerifyScreenState extends ConsumerState<PhoneVerifyScreen> {
  final _otpKey = GlobalKey<OtpBoxesState>();
  final _phoneController = TextEditingController();
  Timer? _timer;
  int _secondsRemaining = 30;
  bool _loading = false;
  bool _sending = false;
  bool _hydrating = true;
  bool _needsPhoneEntry = false;
  String? _error;
  String _code = '';
  bool _initialSendDone = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _hydrateAndSend());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _phoneController.dispose();
    super.dispose();
  }

  String _normalizePhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('0')) digits = digits.substring(1);
    if (digits.startsWith('91') && digits.length == 12) {
      digits = digits.substring(2);
    }
    return digits;
  }

  Future<void> _hydrateAndSend() async {
    final draft = ref.read(registrationDraftProvider);
    try {
      final auth = ref.read(authRepositoryProvider);
      final me = await auth.currentUser();
      if (me != null) {
        draft.pendingAuthUserId ??= me.$id;
        if (draft.email.isEmpty && me.email.isNotEmpty) {
          draft.email = me.email;
        }
        if (draft.phone.isEmpty && me.phone.trim().isNotEmpty) {
          draft.phone = me.phone.trim();
        }
      }
    } catch (_) {}

    if (!mounted) return;
    if (draft.phone.isEmpty) {
      setState(() {
        _needsPhoneEntry = true;
        _hydrating = false;
      });
      return;
    }

    setState(() {
      _needsPhoneEntry = false;
      _hydrating = false;
    });
    await _sendInitial();
  }

  void _startTimer() {
    _secondsRemaining = 30;
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        if (_secondsRemaining > 0) {
          _secondsRemaining--;
        } else {
          t.cancel();
        }
      });
    });
  }

  Future<void> _sendInitial() async {
    if (_initialSendDone) return;
    _initialSendDone = true;
    await _resend(silent: true);
  }

  Future<void> _confirmPhoneAndSend() async {
    final digits = _normalizePhone(_phoneController.text);
    if (digits.length != 10) {
      setState(() => _error = 'Enter a valid 10-digit mobile number');
      return;
    }
    final draft = ref.read(registrationDraftProvider);
    draft.phone = '+91$digits';
    if (draft.whatsapp.isEmpty) draft.whatsapp = draft.phone;
    setState(() {
      _needsPhoneEntry = false;
      _error = null;
    });
    _initialSendDone = false;
    await _sendInitial();
  }

  Future<void> _resend({bool silent = false}) async {
    final draft = ref.read(registrationDraftProvider);
    final userId = draft.pendingAuthUserId;
    if (userId == null || draft.phone.isEmpty) {
      setState(() {
        _needsPhoneEntry = true;
        _error = 'Enter your mobile number to continue.';
      });
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final normalized = await ref.read(authRepositoryProvider).sendPhoneOtp(
            userId: userId,
            phone: draft.phone,
            email: draft.email,
          );
      draft.phone = normalized;
      _otpKey.currentState?.clear();
      _startTimer();
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              draft.email.isNotEmpty
                  ? 'Code sent to ${draft.email} (SMS coming soon)'
                  : 'Verification code sent to your email',
            ),
          ),
        );
      }
    } catch (e) {
      setState(() => _error = friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _verify([String? code]) async {
    final otp = code ?? _code;
    if (otp.length != 6) {
      setState(() => _error = 'Enter the full 6-digit code');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final draft = ref.read(registrationDraftProvider);
      if (draft.pendingAuthUserId == null) {
        throw Exception('Registration state lost. Please start over.');
      }
      final phone = await ref.read(authRepositoryProvider).verifyPhoneOtp(
            userId: draft.pendingAuthUserId!,
            otp: otp,
          );
      draft.phone = phone;
      draft.phoneVerified = true;
      if (draft.whatsapp.isEmpty) draft.whatsapp = phone;
      if (!mounted) return;
      widget.onVerified();
    } catch (e) {
      _otpKey.currentState?.clear();
      setState(() => _error = friendlyAuthError(
            e,
            fallback: 'Incorrect or expired code. Please try again.',
          ));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final timerText = _secondsRemaining > 0
        ? '00:${_secondsRemaining.toString().padLeft(2, '0')}'
        : '00:00';
    final draft = ref.watch(registrationDraftProvider);
    final phone = draft.phone.isEmpty ? 'your phone' : draft.phone;

    return LiveStageShell(
      child: Builder(
        builder: (context) {
          final vox = context.amoraliv;
          return SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      children: [
                        Center(child: LiveWordmark(height: 34)),
                        SizedBox(height: 22),
                        LiveHeroTitle(leading: 'Verify your ', accent: 'phone'),
                        SizedBox(height: 16),
                        if (_hydrating)
                          Padding(
                            padding: EdgeInsets.only(top: 40),
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: Color(0xFFFA22CC),
                            ),
                          )
                        else if (_needsPhoneEntry) ...[
                          Text(
                            'Enter the mobile number to verify.',
                            style: TextStyle(
                              color: vox.subtle,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 28),
                          TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(10),
                            ],
                            style: TextStyle(
                              color: vox.ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                            decoration: InputDecoration(
                              hintText: '10-digit number',
                              prefixIcon: Padding(
                                padding: EdgeInsets.only(left: 18, right: 4),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '+91',
                                      style: TextStyle(
                                        color: vox.ink,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    Container(
                                      width: 1,
                                      height: 20,
                                      color: vox.border,
                                    ),
                                    SizedBox(width: 4),
                                  ],
                                ),
                              ),
                              hintStyle:
                                  TextStyle(color: vox.muted, fontSize: 15),
                              fillColor: vox.inputFill,
                              filled: true,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 18,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(28),
                                borderSide:
                                    BorderSide(color: vox.border, width: 1.5),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(28),
                                borderSide: BorderSide(
                                  color: Color(0xFFFA22CC),
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                          if (_error != null) ...[
                            SizedBox(height: 12),
                            Text(
                              _error!,
                              style: TextStyle(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                          SizedBox(height: 32),
                          Container(
                            width: double.infinity,
                            height: 56,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFA22CC)
                                      .withValues(alpha: 0.35),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: _sending ? null : _confirmPhoneAndSend,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(28),
                                ),
                              ),
                              child: _sending
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'Send Code',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ] else ...[
                          Text.rich(
                            TextSpan(
                              style: TextStyle(
                                color: vox.subtle,
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                height: 1.45,
                              ),
                              children: [
                                TextSpan(
                                  text:
                                      'Enter the 6-digit code for\n',
                                ),
                                TextSpan(
                                  text: phone,
                                  style: TextStyle(
                                    color: vox.ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                TextSpan(
                                  text: draft.email.isNotEmpty
                                      ? '\n(sent to ${draft.email} until SMS is enabled)'
                                      : '\n(sent to your registered email until SMS is enabled)',
                                  style: TextStyle(
                                    color: vox.muted,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 40),
                          if (_sending)
                            Padding(
                              padding: EdgeInsets.only(bottom: 20),
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFFFA22CC),
                                ),
                              ),
                            ),
                          OtpBoxes(
                            key: _otpKey,
                            onChanged: (v) => _code = v,
                            onCompleted: (code) {
                              FocusManager.instance.primaryFocus?.unfocus();
                              _verify(code);
                            },
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: widget.onChangeNumber,
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                'Change Number?',
                                style: TextStyle(
                                  color: Color(0xFFFA22CC),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                          if (_error != null) ...[
                            SizedBox(height: 12),
                            Text(
                              _error!,
                              style: TextStyle(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                          SizedBox(height: 28),
                          GestureDetector(
                            onTap: (_secondsRemaining == 0 && !_sending)
                                ? () => _resend()
                                : null,
                            child: RichText(
                              textAlign: TextAlign.center,
                              text: TextSpan(
                                style: TextStyle(
                                  color: vox.subtle,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                                children: [
                                  TextSpan(text: 'Resend Code '),
                                  TextSpan(
                                    text: _secondsRemaining == 0
                                        ? '(tap to resend)'
                                        : '(Available In $timerText)',
                                    style: TextStyle(
                                      color: _secondsRemaining == 0
                                          ? Color(0xFFFA22CC)
                                          : vox.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(height: 40),
                          Container(
                            width: double.infinity,
                            height: 56,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(28),
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFA22CC), Color(0xFF936CE0), Color(0xFF34ACEA)],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFA22CC)
                                      .withValues(alpha: 0.35),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: _loading
                                  ? null
                                  : () {
                                      FocusManager.instance.primaryFocus
                                          ?.unfocus();
                                      _verify();
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(28),
                                ),
                              ),
                              child: _loading
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'Verify Phone',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                        SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
