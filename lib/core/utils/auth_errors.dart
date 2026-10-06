import 'package:appwrite/appwrite.dart';

/// Maps Appwrite / network failures to short messages users can act on.
String friendlyAuthError(Object error, {String fallback = 'Something went wrong. Please try again.'}) {
  if (error is AppwriteException) {
    final code = error.code ?? 0;
    final type = (error.type ?? '').toLowerCase();
    final message = (error.message ?? '').toLowerCase();

    // Token / OTP session failures only — not password login.
    if (type.contains('user_invalid_token') ||
        message.contains('invalid token') ||
        message.contains('invalid `secret`') ||
        message.contains('invalid secret')) {
      return 'Incorrect or expired code. Please try again.';
    }
    // Guest / missing session during signup/profile save.
    if (type.contains('general_unauthorized') ||
        message.contains('missing scopes') ||
        message.contains('role: guests') ||
        message.contains('(role: guests)')) {
      return 'Could not save your profile. Please go back, verify the email code again, then continue.';
    }
    if (type.contains('user_invalid_credentials') ||
        message.contains('invalid credentials')) {
      return 'Incorrect email or password.';
    }
    if (code == 401 &&
        (message.contains('password') || message.contains('credentials'))) {
      return 'Incorrect email or password.';
    }
    if (code == 401 || code == 403) {
      // Prefer the caller’s context-specific fallback (e.g. KYC submit) so we
      // don’t blame “email OTP” for an expired session during later steps.
      if (fallback != 'Something went wrong. Please try again.') {
        return fallback;
      }
      if (message.contains('collection') ||
          message.contains('document') ||
          type.contains('collection') ||
          type.contains('document')) {
        return 'Could not save your profile data. Please try again.';
      }
      return 'Your session expired. Please sign in again and continue.';
    }
    if (code == 404 ||
        type.contains('user_not_found') ||
        message.contains('user with the requested id could not be found') ||
        message.contains('no account')) {
      return 'No account found with this email.';
    }
    if (code == 409 || type.contains('user_already_exists') || message.contains('already exists')) {
      return 'An account with this email already exists. Try signing in.';
    }
    if (code == 429 || message.contains('rate limit')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    if (type.contains('password') || message.contains('password')) {
      if (message.contains('same') || message.contains('history')) {
        return 'Choose a different password than your previous ones.';
      }
      if (message.contains('short') || message.contains('least')) {
        return 'Password is too short. Use at least 8 characters.';
      }
      return 'Password could not be updated. Please try a stronger password.';
    }
    if (code == 400) {
      if (message.contains('email')) return 'Enter a valid email address.';
      if (message.contains('password')) return 'Password does not meet requirements.';
      return 'Please check your details and try again.';
    }
    if (message.isNotEmpty && message.length < 120 && !message.contains('appwriteexception')) {
      // Prefer Appwrite's short message when it's already human-readable.
      final raw = error.message!.trim();
      if (!raw.contains('{') && !raw.contains('https://')) return raw;
    }
    return fallback;
  }

  final text = error.toString();
  if (text.startsWith('Exception: ')) return text.substring(11);
  if (text.length < 120 && !text.contains('AppwriteException')) return text;
  return fallback;
}
