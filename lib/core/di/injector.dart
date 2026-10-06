import 'package:get_it/get_it.dart';
import '../appwrite/appwrite_service.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/data/kyc_repository.dart';
import '../../features/profile/data/profile_repository.dart';
import '../../features/live/data/live_repository.dart';
import '../../features/nearby/data/nearby_repository.dart';
import '../../features/social/data/social_repository.dart';
import '../../features/chat/data/chat_repository.dart';
import '../../features/calls/data/calls_repository.dart';
import '../../features/wallet/data/wallet_repository.dart';
import '../../features/earnings/data/earnings_repository.dart';
import '../../features/commerce/data/commerce_repository.dart';
import '../../features/leaderboard/data/leaderboard_repository.dart';
import '../../features/notifications/data/notifications_repository.dart';
import '../../features/support/data/report_repository.dart';

final GetIt sl = GetIt.instance;

void configureDependencies() {
  if (sl.isRegistered<AppwriteService>()) return;

  final appwrite = AppwriteService();
  sl.registerSingleton<AppwriteService>(appwrite);

  sl.registerLazySingleton(() => AuthRepository(sl()));
  sl.registerLazySingleton(() => KycRepository(sl()));
  sl.registerLazySingleton(() => ProfileRepository(sl()));
  sl.registerLazySingleton(() => NearbyRepository(sl()));
  sl.registerLazySingleton(() => LiveRepository(sl()));
  sl.registerLazySingleton(() => SocialRepository(sl()));
  sl.registerLazySingleton(() => ChatRepository(sl()));
  sl.registerLazySingleton(() => CallsRepository(sl()));
  sl.registerLazySingleton(() => WalletRepository(sl()));
  sl.registerLazySingleton(() => EarningsRepository(sl()));
  sl.registerLazySingleton(() => CommerceRepository(sl()));
  sl.registerLazySingleton(() => LeaderboardRepository(sl()));
  sl.registerLazySingleton(() => NotificationsRepository(sl()));
  sl.registerLazySingleton(() => ReportRepository(sl()));
}
