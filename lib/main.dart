import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'core/di/injector.dart';
import 'core/push/firebase_background.dart';
import 'core/push/push_service.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/calls/data/callkit_service.dart';
import 'features/live/presentation/pip_permission_service.dart';

final navigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
Future<void> callkitBackgroundHandler(CallEvent event) async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    configureDependencies();
  } catch (_) {}
  await CallkitService.instance.handleBackgroundEvent(event);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PipPermissionService.initialize();
  // Boost image cache capacity for zero-jank, smooth scrolling across media & avatar lists
  PaintingBinding.instance.imageCache.maximumSize = 1000;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 300 << 20;
  // Must be registered before runApp so killed-state FCM can raise the
  // full-screen incoming-call notification.
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  try {
    await FlutterCallkitIncoming.onBackgroundMessage(callkitBackgroundHandler);
  } catch (_) {}
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  configureDependencies();
  PushService.instance.init(navigatorKey).catchError((_) {});

  // Hydrate theme + onboarding before first frame.
  ThemeMode initialTheme = ThemeMode.system;
  try {
    final prefs = await SharedPreferences.getInstance();
    
    if (kDebugMode) {
      final keysToReset = [
        'amoraliv_followed_user_ids',
        'amoraliv_unfollowed_user_ids',
        'amoraliv_seen_story_authors',
        'amoraliv_blocked_users',
        'amoraliv_pending_call_join_v1',
        'amoraliv_call_reliability_prompted_v2',
      ];
      for (final key in keysToReset) {
        await prefs.remove(key);
      }
    }

    initialTheme = themeModeFromPrefs(prefs.getString(kThemeModePrefsKey));
    hydrateOnboardingCompleted(
      prefs.getBool(kOnboardingCompletedKey) ?? false,
    );
    AuthRepository.hydrateDevSession(
      prefs.getBool(kDevSessionKey) ?? false,
    );
    hydrateGuestSession(
      prefs.getBool(kGuestSessionKey) ?? false,
    );
  } catch (_) {}

  runApp(
    ProviderScope(
      overrides: [
        themeModeProvider.overrideWith(
          (ref) => ThemeModeController(initial: initialTheme),
        ),
      ],
      child: const AmoraLivApp(),
    ),
  );
}
