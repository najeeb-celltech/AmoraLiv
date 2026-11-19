import 'dart:async';
import 'dart:convert';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as models;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/appwrite/appwrite_service.dart';
import '../../../core/env/app_env.dart';
import '../../../core/push/push_service.dart';
import '../../../core/utils/auth_errors.dart';

const kDevSessionKey = 'amoraliv_dev_session';

class AuthResult {
  final String userId;
  final String email;
  /// Session already exists from a prior OTP — skip verify and finish profile.
  final bool resumeProfileWithoutOtp;
  AuthResult({
    required this.userId,
    required this.email,
    this.resumeProfileWithoutOtp = false,
  });
}

class AuthRepository {
  AuthRepository(this._svc);
  final AppwriteService _svc;

  static bool _isDevSession = false;
  static bool _persistToPrefs = false;
  static bool get isDevSession => _isDevSession;
  static void setDevSession(bool value) => _isDevSession = value;
  static void hydrateDevSession(bool value) {
    _isDevSession = value;
    _persistToPrefs = true;
  }

  static void _persistDevSession(bool value) {
    _isDevSession = value;
    if (_persistToPrefs) {
      unawaited(_saveDevSessionPref(value));
    }
  }

  static Future<void> _saveDevSessionPref(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kDevSessionKey, value);
    } catch (_) {}
  }

  Map<String, dynamic> _decodeExecution(String raw, int statusCode) {
    if (raw.trim().isEmpty) {
      throw Exception('Auth service unavailable ($statusCode). Please try again.');
    }
    try {
      return (jsonDecode(raw) as Map).cast<String, dynamic>();
    } catch (_) {
      throw Exception('Auth service returned an invalid response. Try again.');
    }
  }

  Future<Map<String, dynamic>> _runEmailOtp(Map<String, dynamic> body) async {
    final res = await _svc.functions.createExecution(
      functionId: AppEnv.fnEmailOtp,
      body: jsonEncode(body),
      xasync: false,
    );
    final map = _decodeExecution(res.responseBody, res.responseStatusCode);
    if (res.status == 'failed' ||
        res.responseStatusCode >= 400 ||
        map['ok'] != true) {
      throw Exception(
        (map['error'] as String?) ??
            'Could not process verification. Try again.',
      );
    }
    return map;
  }

  Future<Map<String, dynamic>> _runPhoneOtp(Map<String, dynamic> body) async {
    final res = await _svc.functions.createExecution(
      functionId: AppEnv.fnPhoneOtp,
      body: jsonEncode(body),
      xasync: false,
    );
    final map = _decodeExecution(res.responseBody, res.responseStatusCode);
    if (res.status == 'failed' ||
        res.responseStatusCode >= 400 ||
        map['ok'] != true) {
      throw Exception(
        (map['error'] as String?) ??
            'Could not process phone verification. Try again.',
      );
    }
    return map;
  }

  /// Sends a phone OTP (delivered via email / optional SMS).
  Future<String> sendPhoneOtp({
    required String userId,
    required String phone,
    required String email,
  }) async {
    try {
      final map = await _runPhoneOtp({
        'action': 'send',
        'userId': userId,
        'phone': phone,
        'email': email.trim().toLowerCase(),
      });
      return (map['phone'] as String?) ?? phone;
    } on AppwriteException catch (e) {
      throw Exception(friendlyAuthError(e));
    }
  }

  /// Verifies phone OTP; returns normalized `+91…` phone on success.
  Future<String> verifyPhoneOtp({
    required String userId,
    required String otp,
  }) async {
    try {
      final map = await _runPhoneOtp({
        'action': 'verify',
        'userId': userId,
        'otp': otp,
      });
      final phone = (map['phone'] as String?) ?? '';
      if (phone.isEmpty) {
        throw Exception('Incorrect or expired code. Please try again.');
      }
      return phone;
    } on AppwriteException catch (e) {
      throw Exception(friendlyAuthError(
        e,
        fallback: 'Incorrect or expired code. Please try again.',
      ));
    }
  }

  Future<models.User> _requireUser() async {
    final me = await currentUser();
    if (me == null) {
      throw Exception('Could not create your login session. Please try again.');
    }
    return me;
  }

  Future<models.Session> _signInWithPasswordSession({
    required String email,
    required String password,
  }) async {
    final session = await _svc.account.createEmailPasswordSession(
      email: email.trim().toLowerCase(),
      password: password,
    );
    _svc.applySession(session);
    return session;
  }

  Future<models.Session> _signInWithTokenSession({
    required String userId,
    required String secret,
  }) async {
    final session = await _svc.account.createSession(
      userId: userId,
      secret: secret,
    );
    _svc.applySession(session);
    return session;
  }

  /// Sends a 6-digit code to [email].
  ///
  /// Prefers Appwrite Email OTP (enabled on the project). If that provider
  /// fails, falls back to a plain-text Resend message with the same 6-digit UI.
  Future<String> _sendOtpEmail({
    required String email,
    required String purpose,
    String? userId,
  }) async {
    final normalized = email.trim().toLowerCase();
    final uid = userId?.trim() ?? '';

    try {
      final token = await _svc.account.createEmailToken(
        userId: uid.isNotEmpty ? uid : ID.unique(),
        email: normalized,
      );
      if (token.userId.isEmpty) {
        throw Exception('Could not send verification code. Please try again.');
      }
      return token.userId;
    } on AppwriteException catch (e) {
      // Existing-account 409 on reset: look up via function, then retry Appwrite.
      if (e.code == 409 && uid.isEmpty) {
        try {
          final map = await _runEmailOtp({
            'action': 'send',
            'purpose': purpose,
            'email': normalized,
          });
          return map['userId'] as String? ?? '';
        } catch (_) {
          throw Exception(friendlyAuthError(
            e,
            fallback: 'Could not send verification code. Please try again.',
          ));
        }
      }
      // Appwrite email provider failed — send a simple Resend message instead.
      try {
        return await _sendResendOtp(
          email: normalized,
          purpose: purpose,
          userId: uid.isEmpty ? null : uid,
        );
      } catch (_) {
        throw Exception(friendlyAuthError(
          e,
          fallback: 'Could not send the email. Please try again.',
        ));
      }
    }
  }

  Future<String> _sendResendOtp({
    required String email,
    required String purpose,
    String? userId,
  }) async {
    final map = await _runEmailOtp({
      'action': 'send',
      'purpose': purpose,
      'email': email.trim().toLowerCase(),
      if (userId != null && userId.isNotEmpty) 'userId': userId,
    });
    final id = map['userId'] as String? ?? '';
    if (id.isEmpty) {
      throw Exception('Could not send verification code. Please try again.');
    }
    return id;
  }

  /// Verifies OTP and opens a durable Appwrite session.
  ///
  /// Tries Appwrite Email OTP first (`createSession` with the emailed code),
  /// then the Resend-backed function OTP. Password login is only used after
  /// the code has already been verified.
  Future<void> _verifyOtpAndCreateSession({
    required String userId,
    required String otp,
    String? email,
    String? password,
  }) async {
    final code = otp.replaceAll(RegExp(r'\D'), '');
    final mail = email?.trim().toLowerCase() ?? '';
    final pass = password ?? '';

    try {
      await _signInWithTokenSession(userId: userId, secret: code);
      await _requireUser();
      return;
    } catch (_) {
      // Not an Appwrite Email OTP — try the Resend-stored code next.
    }

    final map = await _runEmailOtp({
      'action': 'verify',
      'userId': userId,
      'otp': code,
    });
    final secret = map['secret'] as String? ?? '';
    final uid = map['userId'] as String? ?? userId;
    if (secret.isEmpty) {
      throw Exception('Incorrect or expired code. Please try again.');
    }

    if (mail.isNotEmpty && pass.isNotEmpty) {
      try {
        await signOut(clearPush: false);
        await _signInWithPasswordSession(email: mail, password: pass);
        await _requireUser();
        return;
      } catch (_) {}
    }

    try {
      await signOut(clearPush: false);
      await _signInWithTokenSession(userId: uid, secret: secret);
      await _requireUser();
    } on AppwriteException catch (e) {
      throw Exception(friendlyAuthError(
        e,
        fallback: 'Could not create your login session. Please try again.',
      ));
    }
  }

  /// Ensures there is an active Appwrite account session for profile writes.
  Future<void> ensureSignedIn({String? email, String? password}) async {
    if (await currentUser() != null) return;

    final mail = email?.trim().toLowerCase() ?? '';
    final pass = password ?? '';
    if (mail.isEmpty || pass.isEmpty) {
      throw Exception(
        'Could not save your profile because you are not signed in. Go back and verify your email code again.',
      );
    }

    try {
      await _signInWithPasswordSession(email: mail, password: pass);
    } on AppwriteException catch (e) {
        try {
        await signOut(clearPush: false);
        await _signInWithPasswordSession(email: mail, password: pass);
      } on AppwriteException {
        throw Exception(friendlyAuthError(
          e,
          fallback: 'Could not sign you in to save your profile. Please try again.',
        ));
      }
    }

    await _requireUser();
  }

  /// Step 1 — create auth user with password and send email OTP (Resend).
  Future<AuthResult> registerAndSendOtp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    models.User user;
    final normalized = email.trim().toLowerCase();

    // Dev bypass
    if (normalized == 'dev@amoraliv.com' || normalized == 'dev') {
      _persistDevSession(true);
      return AuthResult(
        userId: 'dev_user_001',
        email: normalized,
        resumeProfileWithoutOtp: true,
      );
    }

    // Already signed in from a previous OTP attempt → finish profile next.
    final existingSession = await currentUser();
    if (existingSession != null &&
        (existingSession.email).toLowerCase() == normalized) {
      return AuthResult(
        userId: existingSession.$id,
        email: normalized,
        resumeProfileWithoutOtp: true,
      );
    }

    try {
      user = await _svc.account.create(
        userId: ID.unique(),
        email: normalized,
        password: password,
        name: displayName,
      );
    } on AppwriteException catch (e) {
      if (e.code == 409) {
        // Account already exists — continue signup only if password matches.
        try {
          await signOut(clearPush: false);
          await _signInWithPasswordSession(
            email: normalized,
            password: password,
          );
          user = await _requireUser();
        } on AppwriteException catch (loginErr) {
          if (loginErr.code == 401) {
            throw Exception(
              'An account with this email already exists. Sign in with your password, or use Forgot password.',
            );
          }
          throw Exception(friendlyAuthError(loginErr));
        }
      } else {
        throw Exception(friendlyAuthError(e));
      }
    }

    await _sendOtpEmail(
      email: normalized,
      purpose: 'register',
      userId: user.$id,
    );
    return AuthResult(userId: user.$id, email: normalized);
  }

  /// Step 2 — verify OTP and create a session for the user.
  Future<void> verifyOtpAndSignIn({
    required String userId,
    required String otp,
    String? email,
    String? password,
  }) async {
    try {
      await _verifyOtpAndCreateSession(
        userId: userId,
        otp: otp,
        email: email,
        password: password,
      );
    } on AppwriteException catch (e) {
      throw Exception(friendlyAuthError(
        e,
        fallback: 'Incorrect or expired code. Please try again.',
      ));
    }
  }

  /// Existing account sign-in with password.
  Future<void> signInWithPassword({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    // Development bypass credentials for instant development & UI testing
    if ((normalized == 'dev@amoraliv.com' ||
            normalized == 'dev' ||
            normalized == 'admin' ||
            normalized == 'test@amoraliv.com') &&
        (password == 'password123' ||
            password == 'admin123' ||
            password == 'dev123' ||
            password == 'password' ||
            password == '123456')) {
      _persistDevSession(true);
      return;
    }

    try {
      await _signInWithPasswordSession(
        email: normalized,
        password: password,
      );
    } on AppwriteException catch (e) {
      throw Exception(friendlyAuthError(
        e,
        fallback: 'Incorrect email or password.',
      ));
    }
  }

  Future<void> resendOtp({required String userId, required String email}) async {
    try {
      await _sendOtpEmail(
        email: email,
        purpose: 'register',
        userId: userId,
      );
    } on AppwriteException catch (e) {
      throw Exception(friendlyAuthError(e));
    }
  }

  /// Forgot-password step 1: send Resend OTP for an existing account.
  Future<String> beginPasswordReset({required String email}) async {
    try {
      return await _sendResendOtp(
        email: email.trim().toLowerCase(),
        purpose: 'reset',
      );
    } on AppwriteException catch (e) {
      throw Exception(friendlyAuthError(e));
    }
  }

  /// Forgot-password step 2: exchange OTP for a session.
  Future<void> verifyPasswordResetOtp({
    required String userId,
    required String otp,
  }) async {
    try {
      await _verifyOtpAndCreateSession(userId: userId, otp: otp);
    } on AppwriteException catch (e) {
      throw Exception(friendlyAuthError(
        e,
        fallback: 'Incorrect or expired code. Please try again.',
      ));
    }
  }

  /// Forgot-password step 3: set a new password, then sign out.
  Future<void> completePasswordReset({required String newPassword}) async {
    try {
      await _svc.account.updatePassword(password: newPassword);
    } on AppwriteException catch (e) {
      try {
        final res = await _svc.functions.createExecution(
          functionId: AppEnv.fnPasswordReset,
          body: jsonEncode({
            'action': 'set_password',
            'password': newPassword,
          }),
          xasync: false,
        );
        final map = _decodeExecution(res.responseBody, res.responseStatusCode);
        if (res.responseStatusCode >= 400 || map['ok'] != true) {
          throw Exception(
            (map['error'] as String?) ??
                'Could not update password. Please try again.',
          );
        }
      } catch (_) {
        throw Exception(friendlyAuthError(
          e,
          fallback: 'Could not update password. Please try again.',
        ));
      }
    }

    await signOut();
  }

  Future<models.User?> currentUser() async {
    if (_isDevSession) {
      return models.User.fromMap({
        r'$id': 'dev_user_001',
        r'$createdAt': '2026-01-01T00:00:00.000Z',
        r'$updatedAt': '2026-01-01T00:00:00.000Z',
        'name': 'Amora Developer',
        'registration': '2026-01-01T00:00:00.000Z',
        'status': true,
        'labels': <String>[],
        'passwordUpdate': '2026-01-01T00:00:00.000Z',
        'email': 'dev@amoraliv.com',
        'phone': '+919999999999',
        'emailVerification': true,
        'phoneVerification': true,
        'mfa': false,
        'prefs': <String, dynamic>{},
        'targets': <dynamic>[],
        'accessedAt': '2026-01-01T00:00:00.000Z',
      });
    }
    try {
      return await _svc.account.get();
    } on AppwriteException {
      return null;
    }
  }

  Future<void> signOut({bool clearPush = true}) async {
    final wasDev = _isDevSession;
    _persistDevSession(false);
    if (wasDev) return;
    if (clearPush) {
      try {
        await PushService.instance.unbindForLogout();
      } catch (_) {}
    }
    try {
      await _svc.account.deleteSession(sessionId: 'current');
    } catch (_) {}
    _svc.clearSession();
  }

  Future<void> updatePasswordIfNeeded(String newPassword) async {
    try {
      await _svc.account.updatePassword(password: newPassword);
    } on AppwriteException {
      // Password already set on account.create() — safe to ignore.
    }
  }
}
