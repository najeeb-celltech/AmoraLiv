import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/auth_errors.dart';
import '../../../core/utils/validators.dart';
import 'auth_providers.dart';
import 'live_auth_widgets.dart';
import 'live_stage_shell.dart';

class ForgotPasswordEmailScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onCodeSent;

  const ForgotPasswordEmailScreen({
    super.key,
    required this.onBack,
    required this.onCodeSent,
  });

  @override
  ConsumerState<ForgotPasswordEmailScreen> createState() =>
      _ForgotPasswordEmailScreenState();
}

class _ForgotPasswordEmailScreenState
    extends ConsumerState<ForgotPasswordEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final email = _emailController.text.trim();
      final auth = ref.read(authRepositoryProvider);
      final draft = ref.read(registrationDraftProvider);
      draft.email = email;
      draft.pendingAuthUserId = await auth.beginPasswordReset(email: email);
      if (!mounted) return;
      widget.onCodeSent();
    } catch (e) {
      setState(() => _error = friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LiveStageShell(
      onBack: widget.onBack,
      child: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.fromLTRB(24, 56, 24, 28),
            children: [
              Center(child: LiveWordmark(height: 34)),
              SizedBox(height: 22),
              LiveHeroTitle(leading: 'Forgot ', accent: 'password'),
              SizedBox(height: 12),
              Text(
                'Enter the email on your account. We’ll send a 6-digit code so you can get back on stage.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.62),
                  fontSize: 15,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 28),
              LiveFieldLabel('Email'),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: TextStyle(
                    color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return 'Email required';
                  if (!isValidEmail(v.trim())) return 'Enter a valid email';
                  return null;
                },
                decoration: liveFieldDecoration(context, hint: 'you@email.com'),
              ),
              if (_error != null) ...[
                SizedBox(height: 12),
                Text(_error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: Colors.redAccent, fontWeight: FontWeight.w600)),
              ],
              SizedBox(height: 32),
              LiveGradientButton(
                label: 'Send Code',
                loading: _loading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
