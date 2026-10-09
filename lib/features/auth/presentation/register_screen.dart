import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:amoraliv/core/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/injector.dart';
import '../../../core/utils/auth_errors.dart';
import '../../../core/utils/validators.dart';
import '../../profile/data/profile_repository.dart';
import 'auth_providers.dart';

class _UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}

class RegisterScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onRegister;
  final VoidCallback onSignIn;

  const RegisterScreen({
    super.key,
    required this.onBack,
    required this.onRegister,
    required this.onSignIn,
  });

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _referralController = TextEditingController();

  bool _obscurePassword = true;
  bool _differentWhatsapp = false;
  bool _loading = false;
  String? _errorText;

  Timer? _referralLookupTimer;
  bool _referralLooking = false;
  String? _referrerName;
  String? _referralLookupError;

  @override
  void dispose() {
    _referralLookupTimer?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _whatsappController.dispose();
    _referralController.dispose();
    super.dispose();
  }

  void _onReferralChanged(String raw) {
    final code = raw.trim().toUpperCase();
    _referralLookupTimer?.cancel();
    setState(() {
      _referrerName = null;
      _referralLookupError = null;
      _referralLooking = false;
    });
    if (code.length < 8) return;
    setState(() => _referralLooking = true);
    _referralLookupTimer = Timer(Duration(milliseconds: 380), () {
      _lookupReferrer(code);
    });
  }

  Future<void> _lookupReferrer(String code) async {
    setState(() {
      _referralLooking = true;
      _referralLookupError = null;
      _referrerName = null;
    });
    try {
      final info = await sl<ProfileRepository>().lookupReferrerByCode(code);
      if (!mounted || _referralController.text.trim().toUpperCase() != code) {
        return;
      }
      setState(() {
        _referralLooking = false;
        if (info == null) {
          _referralLookupError = 'No member found with this code';
          _referrerName = null;
        } else {
          _referrerName = info.displayName;
          _referralLookupError = null;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _referralLooking = false;
        _referralLookupError = 'Could not verify code right now';
      });
    }
  }

  String _digitsOnly(String raw) => raw.replaceAll(RegExp(r'\D'), '');

  String _normalizePhone(String raw) {
    var digits = _digitsOnly(raw);
    if (digits.startsWith('0')) digits = digits.substring(1);
    if (digits.startsWith('91') && digits.length == 12) {
      digits = digits.substring(2);
    }
    return digits;
  }

  Future<void> _submit() async {
    setState(() => _errorText = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final draft = ref.read(registrationDraftProvider);
      final phone10 = _normalizePhone(_phoneController.text);
      final whatsapp10 = _differentWhatsapp
          ? _normalizePhone(_whatsappController.text)
          : phone10;

      draft.email = _emailController.text.trim();
      draft.password = _passwordController.text;
      draft.displayName = _nameController.text.trim();
      draft.phone = '+91$phone10';
      draft.whatsapp = '+91$whatsapp10';
      draft.referralCode = _referralController.text.trim().toUpperCase();
      draft.phoneVerified = false;

      final auth = ref.read(authRepositoryProvider);
      final result = await auth.registerAndSendOtp(
        email: draft.email,
        password: draft.password,
        displayName: draft.displayName,
      );
      draft.pendingAuthUserId = result.userId;
      draft.resumeProfileWithoutOtp = result.resumeProfileWithoutOtp;
      if (!mounted) return;
      widget.onRegister();
    } catch (e) {
      setState(() => _errorText = friendlyAuthError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _validateMobile(String? v) {
    final digits = _normalizePhone(v ?? '');
    if (digits.length != 10) return 'Enter a valid 10-digit mobile number';
    return null;
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        color: Color(0xFF333333),
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
    );
  }

  InputDecoration _buildInputDecoration({
    required String hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      filled: false,
      fillColor: Colors.transparent,
      hoverColor: Colors.transparent,
      focusColor: Colors.transparent,
      hintText: hintText,
      hintStyle: TextStyle(
        color: Color(0xFFB8B8B8),
        fontSize: 14.5,
        fontWeight: FontWeight.w400,
      ),
      isDense: true,
      contentPadding: EdgeInsets.symmetric(vertical: 12),
      prefixIcon: prefixIcon,
      prefixIconConstraints: BoxConstraints(
        minWidth: 24,
        minHeight: 24,
      ),
      suffixIcon: suffixIcon,
      suffixIconConstraints: BoxConstraints(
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
    );
  }

  Widget _phonePrefix() {
    return Padding(
      padding: EdgeInsets.only(right: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.phone_outlined,
            color: Color(0xFFA0A0A0),
            size: 20,
          ),
          SizedBox(width: 8),
          Text(
            '+91',
            style: TextStyle(
              color: Color(0xFF333333),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(width: 8),
          Container(
            width: 1.2,
            height: 18,
            color: Color(0xFFE5E5E5),
          ),
        ],
      ),
    );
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
                // Scrollable centered form with constrained width
                Center(
                  child: SingleChildScrollView(
                    physics: BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: 36,
                      vertical: 32,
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
                              // Amora Logo on top of sign up section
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

                              // Full Name
                              _buildFieldLabel('Full Name'),
                              SizedBox(height: 2),
                              TextFormField(
                                controller: _nameController,
                                textCapitalization: TextCapitalization.words,
                                autofillHints: null,
                                style: TextStyle(
                                  color: Color(0xFF222222),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                ),
                                cursorColor: Color(0xFF56CCF2),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Please enter your name';
                                  }
                                  return null;
                                },
                                decoration: _buildInputDecoration(
                                  hintText: 'Enter your name',
                                  prefixIcon: Padding(
                                    padding: EdgeInsets.only(right: 12),
                                    child: Icon(
                                      Icons.person_outline_rounded,
                                      color: Color(0xFFA0A0A0),
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),

                              SizedBox(height: 20),

                              // Email
                              _buildFieldLabel('Email'),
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
                                    return 'Please enter your email';
                                  }
                                  if (!isValidEmail(v.trim())) {
                                    return 'Enter a valid email address';
                                  }
                                  return null;
                                },
                                decoration: _buildInputDecoration(
                                  hintText: 'Enter your email',
                                  prefixIcon: Padding(
                                    padding: EdgeInsets.only(right: 12),
                                    child: Icon(
                                      Icons.mail_outline_rounded,
                                      color: Color(0xFFA0A0A0),
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),

                              SizedBox(height: 20),

                              // Password
                              _buildFieldLabel('Password'),
                              SizedBox(height: 2),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                autofillHints: null,
                                style: TextStyle(
                                  color: Color(0xFF222222),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                ),
                                cursorColor: Color(0xFFE040FB),
                                validator: (v) {
                                  if (v == null || v.length < 8) {
                                    return 'Password must be at least 8 characters';
                                  }
                                  return null;
                                },
                                decoration: _buildInputDecoration(
                                  hintText: 'At least 8 characters',
                                  prefixIcon: Padding(
                                    padding: EdgeInsets.only(right: 12),
                                    child: Icon(
                                      Icons.lock_outline_rounded,
                                      color: Color(0xFFA0A0A0),
                                      size: 20,
                                    ),
                                  ),
                                  suffixIcon: IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      color: Color(0xFFA0A0A0),
                                      size: 19,
                                    ),
                                    onPressed: () => setState(
                                      () => _obscurePassword = !_obscurePassword,
                                    ),
                                  ),
                                ).copyWith(
                                  focusedBorder: UnderlineInputBorder(
                                    borderSide: BorderSide(
                                      color: Color(0xFFE040FB),
                                      width: 1.8,
                                    ),
                                  ),
                                ),
                              ),

                              SizedBox(height: 20),

                              // Mobile Number
                              _buildFieldLabel('Mobile Number'),
                              SizedBox(height: 2),
                              TextFormField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                autofillHints: null,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(10),
                                ],
                                style: TextStyle(
                                  color: Color(0xFF222222),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                ),
                                cursorColor: Color(0xFF56CCF2),
                                validator: _validateMobile,
                                decoration: _buildInputDecoration(
                                  hintText: '10-digit mobile number',
                                  prefixIcon: _phonePrefix(),
                                ),
                              ),

                              SizedBox(height: 10),

                              // Checkbox: Different WhatsApp Number
                              Theme(
                                data: Theme.of(context).copyWith(
                                  checkboxTheme: CheckboxThemeData(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    side: BorderSide(
                                      color: Color(0xFFB8B8B8),
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                                child: CheckboxListTile(
                                  value: _differentWhatsapp,
                                  onChanged: (v) {
                                    setState(() {
                                      _differentWhatsapp = v ?? false;
                                      if (_differentWhatsapp &&
                                          _whatsappController.text.isEmpty) {
                                        _whatsappController.text =
                                            _normalizePhone(_phoneController.text);
                                      }
                                    });
                                  },
                                  contentPadding: EdgeInsets.zero,
                                  controlAffinity: ListTileControlAffinity.leading,
                                  dense: true,
                                  activeColor: Color(0xFFA174E6),
                                  title: Text(
                                    'I have a different WhatsApp number',
                                    style: TextStyle(
                                      color: Color(0xFF555555),
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),

                              // WhatsApp field (if different)
                              if (_differentWhatsapp) ...[
                                SizedBox(height: 6),
                                _buildFieldLabel('WhatsApp Number'),
                                SizedBox(height: 2),
                                TextFormField(
                                  controller: _whatsappController,
                                  keyboardType: TextInputType.phone,
                                  autofillHints: null,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(10),
                                  ],
                                  style: TextStyle(
                                    color: Color(0xFF222222),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w400,
                                  ),
                                  cursorColor: Color(0xFF56CCF2),
                                  validator: _validateMobile,
                                  decoration: _buildInputDecoration(
                                    hintText: '10-digit WhatsApp number',
                                    prefixIcon: _phonePrefix(),
                                  ),
                                ),
                                SizedBox(height: 14),
                              ],

                              SizedBox(height: 8),

                              // Referral Code (optional)
                              _buildFieldLabel('Referral Code (Optional)'),
                              SizedBox(height: 2),
                              TextFormField(
                                controller: _referralController,
                                textCapitalization: TextCapitalization.characters,
                                keyboardType: TextInputType.visiblePassword,
                                autocorrect: false,
                                enableSuggestions: false,
                                autofillHints: null,
                                style: TextStyle(
                                  color: Color(0xFF222222),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.2,
                                ),
                                cursorColor: Color(0xFF56CCF2),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'[A-Za-z0-9]'),
                                  ),
                                  LengthLimitingTextInputFormatter(16),
                                  _UpperCaseTextFormatter(),
                                ],
                                onChanged: _onReferralChanged,
                                decoration: _buildInputDecoration(
                                  hintText: 'e.g. VXABC123',
                                  prefixIcon: Padding(
                                    padding: EdgeInsets.only(right: 12),
                                    child: Icon(
                                      CupertinoIcons.gift_fill,
                                      color: Color(0xFFA0A0A0),
                                      size: 20,
                                    ),
                                  ),
                                  suffixIcon: _referralLooking
                                      ? Padding(
                                          padding: EdgeInsets.all(12),
                                          child: SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          ),
                                        )
                                      : (_referrerName != null
                                          ? Icon(
                                              Icons.check_circle_rounded,
                                              color: Color(0xFF10B981),
                                              size: 20,
                                            )
                                          : null),
                                ),
                              ),

                              // Referral feedback text
                              if (_referrerName != null) ...[
                                SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 15,
                                      color: Color(0xFF10B981),
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Referred by $_referrerName',
                                      style: TextStyle(
                                        color: Color(0xFF10B981),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ] else if (_referralLookupError != null) ...[
                                SizedBox(height: 6),
                                Text(
                                  _referralLookupError!,
                                  style: TextStyle(
                                    color: Color(0xFFE53935),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],

                              // Error banner
                              if (_errorText != null) ...[
                                SizedBox(height: 16),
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
                                    _errorText!,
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

                              // CREATE ACCOUNT Button (Same Cyan -> Purple -> Magenta gradient pill)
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
                                              'CREATE ACCOUNT',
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
                                      'Or sign up with',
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

                              // Already have an account? Sign In (just below create account button)
                              Center(
                                child: GestureDetector(
                                  onTap: widget.onSignIn,
                                  behavior: HitTestBehavior.opaque,
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(vertical: 4),
                                    child: Text.rich(
                                      TextSpan(
                                        text: 'Already have an account? ',
                                        style: TextStyle(
                                          color: Color(0xFF757575),
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w400,
                                        ),
                                        children: [
                                          TextSpan(
                                            text: 'Sign In',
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
