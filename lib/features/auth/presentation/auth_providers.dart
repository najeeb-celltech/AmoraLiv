import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/injector.dart';
import '../../profile/data/profile_repository.dart';
import '../data/auth_repository.dart';
import '../data/kyc_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((_) => sl<AuthRepository>());
final profileRepositoryProvider = Provider<ProfileRepository>((_) => sl<ProfileRepository>());
final kycRepositoryProvider = Provider<KycRepository>((_) => sl<KycRepository>());

class RegistrationDraft {
  String email = '';
  String password = '';
  String displayName = '';
  String phone = '';
  String whatsapp = '';
  String referralCode = '';
  bool phoneVerified = false;
  String? pendingAuthUserId;
  /// True when an OTP was already verified earlier and profile still incomplete.
  bool resumeProfileWithoutOtp = false;
}

final registrationDraftProvider = Provider<RegistrationDraft>((_) => RegistrationDraft());
final profileDraftProvider = Provider<ProfileDraft>((_) => ProfileDraft());
