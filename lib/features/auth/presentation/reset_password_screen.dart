import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/auth_errors.dart';
import 'auth_providers.dart';
import 'live_auth_widgets.dart';
import 'live_stage_shell.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  final VoidCallback onDone;

  const ResetPasswordScreen({super.key, required this.onDone});

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscure = true;
  bool _obscureConfirm = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    if (_passwordController.text != _confirmController.text) {
      setState(() => _error = 'Passwords do not match');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).completePasswordReset(
            newPassword: _passwordController.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Password updated. Please sign in.')),
      );
      widget.onDone();
    } catch (e) {
      setState(() => _error = friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LiveStageShell(
      child: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: EdgeInsets.fromLTRB(24, 48, 24, 28),
            children: [
              Center(child: LiveWordmark(height: 34)),
              SizedBox(height: 22),
              LiveHeroTitle(leading: 'Reset ', accent: 'password'),
              SizedBox(height: 12),
              Text(
                'Create a new password for your account.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.62),
                  fontSize: 15,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 28),
              _field(
                label: 'New Password',
                controller: _passwordController,
                obscure: _obscure,
                onToggle: () => setState(() => _obscure = !_obscure),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Password required';
                  if (v.length < 8) return 'Use at least 8 characters';
                  return null;
                },
              ),
              SizedBox(height: 16),
              _field(
                label: 'Confirm Password',
                controller: _confirmController,
                obscure: _obscureConfirm,
                onToggle: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Confirm your password' : null,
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
                label: 'Update Password',
                loading: _loading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required bool obscure,
    required VoidCallback onToggle,
    required String? Function(String?) validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LiveFieldLabel(label),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          validator: validator,
          style: TextStyle(
              color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
          decoration: liveFieldDecoration(
            context,
            hint: 'Enter password',
            suffixIcon: IconButton(
              onPressed: onToggle,
              icon: Icon(
                obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: Colors.white54,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
