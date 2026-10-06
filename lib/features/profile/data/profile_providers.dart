import 'package:appwrite/models.dart' as models;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/di/injector.dart';
import 'profile_repository.dart';

final profileRepositoryProvider =
    Provider<ProfileRepository>((_) => sl<ProfileRepository>());

/// Current active user profile Document. Re-evaluates whenever profile changes.
final myProfileProvider =
    StateNotifierProvider<MyProfileNotifier, models.Document?>((ref) {
  return MyProfileNotifier();
});

class MyProfileNotifier extends StateNotifier<models.Document?> {
  MyProfileNotifier()
      : super(sl.isRegistered<ProfileRepository>()
            ? sl<ProfileRepository>().peekMine()
            : null) {
    _init();
  }

  void _init() {
    if (sl.isRegistered<ProfileRepository>()) {
      sl<ProfileRepository>().addListener(_onRepoChanged);
      final current = sl<ProfileRepository>().peekMine();
      if (current != null) {
        state = current;
      } else {
        sl<ProfileRepository>().loadMyProfile().then((doc) {
          if (mounted && doc != null) {
            state = doc;
          }
        });
      }
    }
  }

  void _onRepoChanged(models.Document? updated) {
    if (mounted) {
      state = updated;
    }
  }

  void setProfile(models.Document? profile) {
    state = profile;
  }

  @override
  void dispose() {
    if (sl.isRegistered<ProfileRepository>()) {
      sl<ProfileRepository>().removeListener(_onRepoChanged);
    }
    super.dispose();
  }
}
