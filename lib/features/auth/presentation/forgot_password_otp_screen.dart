import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/auth_errors.dart';
import 'auth_providers.dart';
import 'live_auth_widgets.dart';
import 'live_stage_shell.dart';
import 'otp_boxes.dart';

class ForgotPasswordOtpScreen extends ConsumerStatefulWidget {
  final VoidCallback onVerified;
  final VoidCallback onChangeEmail;

  const ForgotPasswordOtpScreen({
    super.key,
    required this.onVerified,
    required this.onChangeEmail,
  });

  @override
  ConsumerState<ForgotPasswordOtpScreen> createState() =>
      _ForgotPasswordOtpScreenState();
}

class _ForgotPasswordOtpScreenState
    extends ConsumerState<ForgotPasswordOtpScreen> {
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
    if (draft.email.isEmpty) return;
    try {
      draft.pendingAuthUserId =
          await ref.read(authRepositoryProvider).beginPasswordReset(email: draft.email);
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
      final userId = draft.pendingAuthUserId;
      if (userId == null || userId.isEmpty) {
        throw Exception('Reset session expired. Please start again.');
      }
      await ref.read(authRepositoryProvider).verifyPasswordResetOtp(
            userId: userId,
            otp: otp,
          );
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
    final draft = ref.watch(registrationDraftProvider);
    final email = draft.email.isEmpty ? 'your email' : draft.email;
    final timerText = _secondsRemaining > 0
        ? '00:${_secondsRemaining.toString().padLeft(2, '0')}'
        : '00:00';

    return LiveStageShell(
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(24, 48, 24, 28),
          children: [
            Center(child: LiveWordmark(height: 34)),
            SizedBox(height: 22),
            LiveHeroTitle(leading: 'Enter the ', accent: 'code'),
            SizedBox(height: 14),
            Text.rich(
              TextSpan(
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.62),
                  fontSize: 16,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
                children: [
                  TextSpan(text: 'We sent a 6-digit code to\n'),
                  TextSpan(
                    text: email,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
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
                onPressed: widget.onChangeEmail,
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
              SizedBox(height: 8),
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
                    ? 'Resend Code'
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
              label: 'Verify Code',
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
