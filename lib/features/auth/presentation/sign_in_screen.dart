import 'package:flutter/material.dart';
import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/auth_errors.dart';
import 'auth_providers.dart';

class SignInScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onSignedIn;
  final VoidCallback onCreateAccount;
  final VoidCallback onForgotPassword;

  const SignInScreen({
    super.key,
    required this.onBack,
    required this.onSignedIn,
    required this.onCreateAccount,
    required this.onForgotPassword,
  });

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).signInWithPassword(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
      if (!mounted) return;
      widget.onSignedIn();
    } catch (e) {
      setState(() => _error = friendlyAuthError(
            e,
            fallback: 'Incorrect email or password.',
          ));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemStatusBarContrastEnforced: false,
          systemNavigationBarColor: Colors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
          systemNavigationBarContrastEnforced: false,
        ),
        child: Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            child: Stack(
              children: [
                // Vertically centered login section
                Center(
                  child: SingleChildScrollView(
                    physics: BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: 36,
                      vertical: 24,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: 420),
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: Theme.of(context).colorScheme.copyWith(
                            surfaceContainerHighest: Colors.transparent,
                          ),
                          inputDecorationTheme: InputDecorationTheme(
                            filled: false,
                            fillColor: Colors.transparent,
                            hoverColor: Colors.transparent,
                            focusColor: Colors.transparent,
                            border: UnderlineInputBorder(
                              borderSide: BorderSide(
                                color: Color(0xFFE5E5E5),
                                width: 1.2,
                              ),
                            ),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(
                                color: Color(0xFFE5E5E5),
                                width: 1.2,
                              ),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(
                                color: Color(0xFF56CCF2),
                                width: 1.8,
                              ),
                            ),
                          ),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // 1. Amora Logo on top of the login section
                              Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Image.asset(
                                      'assets/branding/amoraliv_icon_trans.png',
                                      height: 74,
                                      fit: BoxFit.contain,
                                    ),
                                    SizedBox(height: 10),
                                    Image.asset(
                                      'assets/branding/amoraliv_text_black.png',
                                      height: 20,
                                      fit: BoxFit.contain,
                                    ),
                                  ],
                                ),
                              ),

                              SizedBox(height: 32),

                              // 2. First field: Username or Email
                              Text(
                                'Username or Email',
                                style: TextStyle(
                                  color: Color(0xFF333333),
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.1,
                                ),
                              ),
                              SizedBox(height: 2),

                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: null,
                                style: TextStyle(
                                  color: Color(0xFF222222),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                ),
                                cursorColor: Color(0xFF56CCF2),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Please enter your username or email';
                                  }
                                  return null;
                                },
                                decoration: InputDecoration(
                                  filled: false,
                                  fillColor: Colors.transparent,
                                  hoverColor: Colors.transparent,
                                  focusColor: Colors.transparent,
                                  hintText: 'Type your username or email',
                                  hintStyle: TextStyle(
                                    color: Color(0xFFB8B8B8),
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  prefixIcon: Padding(
                                    padding: EdgeInsets.only(right: 12),
                                    child: Icon(
                                      Icons.person_outline_rounded,
                                      color: Color(0xFFA0A0A0),
                                      size: 20,
                                    ),
                                  ),
                                  prefixIconConstraints: BoxConstraints(
                                    minWidth: 24,
                                    minHeight: 24,
                                  ),
                                  border: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0xFFE5E5E5),
                                      width: 1.2,
                                    ),
                                  ),
                                  enabledBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0xFFE5E5E5),
                                      width: 1.2,
                                    ),
                                  ),
                                  focusedBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0xFF56CCF2),
                                      width: 1.8,
                                    ),
                                  ),
                                  errorBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0xFFE53935),
                                      width: 1.2,
                                    ),
                                  ),
                                  focusedErrorBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0xFFE53935),
                                      width: 1.8,
                                    ),
                                  ),
                                  disabledBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0xFFE5E5E5),
                                      width: 1.2,
                                    ),
                                  ),
                                ),
                              ),

                              SizedBox(height: 24),

                              // Password Label
                              Text(
                                'Password',
                                style: TextStyle(
                                  color: Color(0xFF333333),
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.1,
                                ),
                              ),
                              SizedBox(height: 2),

                              // Password Input Field
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscure,
                                autofillHints: null,
                                style: TextStyle(
                                  color: Color(0xFF222222),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                ),
                                cursorColor: Color(0xFFE040FB),
                                validator: (v) => (v == null || v.isEmpty)
                                    ? 'Please enter your password'
                                    : null,
                                decoration: InputDecoration(
                                  filled: false,
                                  fillColor: Colors.transparent,
                                  hoverColor: Colors.transparent,
                                  focusColor: Colors.transparent,
                                  hintText: 'Type your password',
                                  hintStyle: TextStyle(
                                    color: Color(0xFFB8B8B8),
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  prefixIcon: Padding(
                                    padding: EdgeInsets.only(right: 12),
                                    child: Icon(
                                      Icons.lock_outline_rounded,
                                      color: Color(0xFFA0A0A0),
                                      size: 20,
                                    ),
                                  ),
                                  prefixIconConstraints: BoxConstraints(
                                    minWidth: 24,
                                    minHeight: 24,
                                  ),
                                  suffixIconConstraints: BoxConstraints(
                                    minWidth: 24,
                                    minHeight: 24,
                                  ),
                                  suffixIcon: IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: Icon(
                                      _obscure
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: Color(0xFFA0A0A0),
                                      size: 19,
                                    ),
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                  ),
                                  border: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0xFFE5E5E5),
                                      width: 1.2,
                                    ),
                                  ),
                                  enabledBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0xFFE5E5E5),
                                      width: 1.2,
                                    ),
                                  ),
                                  focusedBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0xFFE040FB),
                                      width: 1.8,
                                    ),
                                  ),
                                  errorBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0xFFE53935),
                                      width: 1.2,
                                    ),
                                  ),
                                  focusedErrorBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0xFFE53935),
                                      width: 1.8,
                                    ),
                                  ),
                                  disabledBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0xFFE53935),
                                      width: 1.2,
                                    ),
                                  ),
                                ),
                              ),

                              SizedBox(height: 12),

                              // Forgot password? Link
                              Align(
                                alignment: Alignment.centerRight,
                                child: GestureDetector(
                                  onTap: widget.onForgotPassword,
                                  behavior: HitTestBehavior.opaque,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 4),
                                    child: Text(
                                      'Forgot password?',
                                      style: TextStyle(
                                        color: Color(0xFF757575),
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              // Error message banner
                              if (_error != null) ...[
                                SizedBox(height: 12),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Color(0xFFFFEBEE),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Color(0xFFFFCDD2),
                                    ),
                                  ),
                                  child: Text(
                                    _error!,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Color(0xFFC62828),
                                      fontWeight: FontWeight.w500,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],

                              SizedBox(height: 28),

                              // LOGIN Button (Cyan -> Violet -> Magenta Gradient Pill)
                              Container(
                                width: double.infinity,
                                height: 48,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  gradient: const LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      Color(0xFFFA22CC),
                                      Color(0xFF936CE0),
                                      Color(0xFF34ACEA),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFA22CC)
                                          .withValues(alpha: 0.35),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(24),
                                    onTap: _loading ? null : _submit,
                                    child: Center(
                                      child: _loading
                                          ? SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                valueColor:
                                                    AlwaysStoppedAnimation<Color>(
                                                  Colors.white,
                                                ),
                                              ),
                                            )
                                          : Text(
                                              'LOGIN',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.8,
                                              ),
                                            ),
                                    ),
                                  ),
                                ),
                              ),

                              SizedBox(height: 24),

                              // Social Auth Divider
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Expanded(child: Divider(color: context.amoraliv.border)),
                                  Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 16),
                                    child: Text(
                                      'Or login with',
                                      style: TextStyle(
                                        color: Color(0xFF757575),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  Expanded(child: Divider(color: context.amoraliv.border)),
                                ],
                              ),
                              SizedBox(height: 20),

                              // Social Auth Buttons
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _buildSocialButton(
                                    child: Image.asset('assets/branding/google_logo.png', width: 24, height: 24),
                                    onTap: () {},
                                  ),
                                  SizedBox(width: 20),
                                  _buildSocialButton(
                                    child: Icon(Icons.apple, size: 28, color: context.amoraliv.ink),
                                    onTap: () {},
                                  ),
                                  SizedBox(width: 20),
                                  _buildSocialButton(
                                    child: Icon(Icons.phone_rounded, size: 24, color: Color(0xFF4B5563)),
                                    onTap: () {},
                                  ),
                                ],
                              ),

                              SizedBox(height: 24),

                              // Don't have an account? Sign Up (just below login button)
                              Center(
                                child: GestureDetector(
                                  onTap: widget.onCreateAccount,
                                  behavior: HitTestBehavior.opaque,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 4),
                                    child: Text.rich(
                                      TextSpan(
                                        text: "Don't have an account? ",
                                        style: TextStyle(
                                          color: Color(0xFF757575),
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w400,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: 'Sign Up',
                                            style: TextStyle(
                                              color: Color(0xFF333333),
                                              fontWeight: FontWeight.w700,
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
                    ),
                  ),
                ),

                // Top Floating Back Navigation Button
                Positioned(
                  top: 8,
                  left: 8,
                  child: IconButton(
                    icon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Color(0xFF333333),
                      size: 20,
                    ),
                    onPressed: widget.onBack,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSocialButton({required Widget child, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 54,
        height: 54,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.amoraliv.border, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: context.amoraliv.ink.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }
}
