import 'package:flutter_test/flutter_test.dart';
import 'package:amoraliv/core/appwrite/appwrite_service.dart';
import 'package:amoraliv/features/auth/data/auth_repository.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Development bypass credentials allow instant dev login and profile access', () async {
    final svc = AppwriteService();
    final authRepo = AuthRepository(svc);
    final profileRepo = ProfileRepository(svc);

    // Initial state
    expect(AuthRepository.isDevSession, isFalse);

    // Sign in with dev credentials
    await authRepo.signInWithPassword(
      email: 'dev@amoraliv.com',
      password: 'password123',
    );

    expect(AuthRepository.isDevSession, isTrue);

    // Check current user
    final user = await authRepo.currentUser();
    expect(user, isNotNull);
    expect(user!.$id, 'dev_user_001');
    expect(user.email, 'dev@amoraliv.com');
    expect(user.name, 'Amora Developer');

    // Check dev profile
    final profile = await profileRepo.loadMyProfile();
    expect(profile, isNotNull);
    expect(profile!.data['authId'], 'dev_user_001');
    expect(profile.data['displayName'], 'Amora Developer');
    expect(profile.data['role'], 'boy');
    expect(profile.data['profileCompleted'], isTrue);

    // Sign out resets state
    await authRepo.signOut();
    expect(AuthRepository.isDevSession, isFalse);
  });
}
