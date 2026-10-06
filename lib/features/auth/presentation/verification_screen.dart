import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/auth_errors.dart';
import 'auth_providers.dart';
import 'live_auth_widgets.dart';
import 'live_stage_shell.dart';
import 'otp_boxes.dart';

class VerificationScreen extends ConsumerStatefulWidget {
  final VoidCallback onVerify;
  final VoidCallback onChangeMobileNumber;

  const VerificationScreen({
    super.key,
    required this.onVerify,
    required this.onChangeMobileNumber,
  });

  @override
  ConsumerState<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends ConsumerState<VerificationScreen> {
  final _otpKey = GlobalKey<OtpBoxesState>();
  Timer? _timer;
  int _secondsRemaining = 30;
  bool _loading = false;
  String? _error;
  String _code = '';

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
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

  Future<void> _resend() async {
    final draft = ref.read(registrationDraftProvider);
    if (draft.pendingAuthUserId == null || draft.email.isEmpty) return;
    try {
      await ref.read(authRepositoryProvider).resendOtp(
            userId: draft.pendingAuthUserId!,
            email: draft.email,
          );
      _otpKey.currentState?.clear();
      _startTimer();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Verification code resent')),
        );
      }
    } catch (e) {
      setState(() => _error = friendlyAuthError(e));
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
      final auth = ref.read(authRepositoryProvider);
      if (draft.pendingAuthUserId == null) {
        throw Exception('Registration state lost. Please start over.');
      }
      await auth.verifyOtpAndSignIn(
        userId: draft.pendingAuthUserId!,
        otp: otp,
        email: draft.email,
        password: draft.password,
      );
      if (!mounted) return;
      widget.onVerify();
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
    final email = draft.email.isEmpty ? 'your email' : draft.email;

    return LiveStageShell(
      child: SafeArea(
        child: ListView(
          physics: BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(24, 48, 24, 28),
          children: [
            Center(child: LiveWordmark(height: 34)),
            SizedBox(height: 22),
            LiveHeroTitle(leading: 'Verify your ', accent: 'account'),
            SizedBox(height: 14),
            Text.rich(
              TextSpan(
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.62),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                ),
                children: [
                  TextSpan(text: 'Enter the 6-digit code sent to\n'),
                  TextSpan(
                    text: email,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(text: '.'),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 36),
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
                onPressed: widget.onChangeMobileNumber,
                child: Text(
                  'Change Email?',
                  style: TextStyle(
                    color: Color(0xFFFA22CC),
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              Text(
                _error!,
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            SizedBox(height: 20),
            GestureDetector(
              onTap: _secondsRemaining == 0 ? _resend : null,
              child: Text(
                _secondsRemaining == 0
                    ? 'Resend Code (tap to resend)'
                    : 'Resend Code (Available In $timerText)',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _secondsRemaining == 0
                      ? Color(0xFFFA22CC)
                      : Colors.white54,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
            SizedBox(height: 32),
            LiveGradientButton(
              label: 'Verify & Continue',
              loading: _loading,
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                _verify();
              },
            ),
          ],
        ),
      ),
    );
  }
}
