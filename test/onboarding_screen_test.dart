import 'package:amoraliv/app.dart';
import 'package:amoraliv/core/appwrite/appwrite_service.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/auth/data/auth_repository.dart';
import 'package:amoraliv/features/auth/presentation/boot_splash_screen.dart';
import 'package:amoraliv/features/auth/presentation/welcome_auth_screen.dart';
import 'package:amoraliv/features/home/presentation/home_shell.dart';
import 'package:amoraliv/features/leaderboard/data/leaderboard_repository.dart';
import 'package:amoraliv/features/onboarding/presentation/onboarding_screen.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';
import 'package:amoraliv/features/social/data/social_repository.dart';
import 'package:amoraliv/features/social/presentation/feed_screen.dart';
import 'package:amoraliv/features/social/presentation/social_providers.dart';
import 'package:amoraliv/features/wallet/data/wallet_repository.dart';
import 'package:amoraliv/features/wallet/presentation/wallet_providers.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAppwriteService extends Fake implements AppwriteService {}

class _FakeGuestAuthRepository extends Fake implements AuthRepository {
  @override
  Future<models.User?> currentUser() async => null;
}

class _FakeSocialRepository extends Fake implements SocialRepository {
  FeedSnapshot _empty(String scope) => FeedSnapshot(
        scope: scope,
        posts: const [],
        stories: const [],
        nextCursor: null,
        fetchedAt: DateTime.now(),
      );

  @override
  Future<FeedSnapshot> prefetchHome({String scope = 'explore'}) async => _empty(scope);

  @override
  FeedSnapshot? peekFeed(String scope) => _empty(scope);

  @override
  Future<FeedSnapshot> fetchHome({
    String scope = 'explore',
    int limit = 8,
    bool force = false,
  }) async =>
      _empty(scope);

  @override
  String avatarUrl(String? fileId) => fileId ?? '';

  @override
  String postImageUrl(String fileId, {bool preview = true}) => fileId;
}

class _FakeWalletRepository extends Fake implements WalletRepository {
  @override
  Future<WalletState> loadWallet() async => WalletState(
        coinBalance: 0,
        earningsCoins: 0,
        lifetimeSpent: 0,
        lifetimeEarned: 0,
      );
}

class _FakeProfileRepository extends Fake implements ProfileRepository {
  @override
  models.Document? peekMine() => null;

  @override
  Future<models.Document?> loadMyProfile({bool force = false}) async => null;

  @override
  void addListener(void Function(models.Document?) listener) {}

  @override
  void removeListener(void Function(models.Document?) listener) {}

  @override
  void forgetMine() {}
}

class _FakeLeaderboardRepository extends Fake implements LeaderboardRepository {
  @override
  Future<void> prefetch() async {}
}

Future<void> _setupAppTestHarness() async {
  SharedPreferences.setMockInitialValues({});
  await sl.reset();
  sl.registerSingleton<AppwriteService>(_FakeAppwriteService());
  sl.registerSingleton<AuthRepository>(_FakeGuestAuthRepository());
  sl.registerSingleton<SocialRepository>(_FakeSocialRepository());
  sl.registerSingleton<WalletRepository>(_FakeWalletRepository());
  sl.registerSingleton<ProfileRepository>(_FakeProfileRepository());
  sl.registerSingleton<LeaderboardRepository>(_FakeLeaderboardRepository());
  AuthRepository.hydrateDevSession(false);
  hydrateGuestSession(false);
  hydrateOnboardingCompleted(false);
}

void main() {
  testWidgets(
    'OnboardingScreen places compact Skip top-right, uses circular arrow Next, and compact Get Started',
    (tester) async {
      int finishedCalls = 0;

      tester.view.physicalSize = const Size(412 * 2, 915 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingScreen(
            onFinished: () => finishedCalls++,
          ),
        ),
      );
      await tester.pump();

      // Page 1: small top-right Skip pill, no bottom SKIP text button.
      final skipFinder = find.byKey(const ValueKey('onboarding_skip_button'));
      expect(skipFinder, findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('SKIP'), findsNothing);

      final skipRect = tester.getRect(skipFinder);
      expect(skipRect.top, lessThan(100));
      expect(skipRect.right, greaterThan(300));
      expect(skipRect.height, lessThanOrEqualTo(36));
      expect(skipRect.width, lessThan(100));

      // Circular arrow Next button centered below page dots (no "Next" label).
      expect(find.text('Next'), findsNothing);
      final nextFinder = find.byKey(const ValueKey('onboarding_next_button'));
      expect(nextFinder, findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);

      final nextRect = tester.getRect(nextFinder);
      expect(nextRect.width, 50);
      expect(nextRect.height, 50);
      expect((nextRect.center.dx - 206).abs(), lessThan(2.0));
      expect(nextRect.top, greaterThan(700));

      // Advance to page 2.
      await tester.tap(nextFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(find.textContaining('Cheer with coins'), findsOneWidget);
      expect(skipFinder, findsOneWidget);
      expect(nextFinder, findsOneWidget);

      // Advance to page 3.
      await tester.tap(nextFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(find.textContaining('Go live, host voice rooms'), findsOneWidget);
      expect(skipFinder, findsNothing);
      expect(nextFinder, findsNothing);

      // Compact centered Get Started pill (much shorter & smaller than full-width CTA).
      final startFinder = find.byKey(const ValueKey('onboarding_get_started_button'));
      expect(startFinder, findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);

      final startRect = tester.getRect(startFinder);
      expect(startRect.height, 42);
      expect(startRect.width, lessThan(220));
      expect((startRect.center.dx - 206).abs(), lessThan(2.0));

      await tester.tap(startFinder);
      await tester.pump();
      expect(finishedCalls, 1);
    },
  );

  testWidgets(
    'OnboardingScreen top-right Skip pill calls onFinished and fits compact viewports without overflow',
    (tester) async {
      int finishedCalls = 0;

      tester.view.physicalSize = const Size(320 * 2, 568 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingScreen(
            onFinished: () => finishedCalls++,
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      final skipFinder = find.byKey(const ValueKey('onboarding_skip_button'));
      expect(skipFinder, findsOneWidget);

      await tester.tap(skipFinder);
      await tester.pump();
      expect(finishedCalls, 1);
    },
  );

  testWidgets(
    'AmoraLivApp routes from onboarding Skip to WelcomeAuthScreen (Sign In / Create Account / Explore as Guest)',
    (tester) async {
      await _setupAppTestHarness();
      addTearDown(() async {
        hydrateOnboardingCompleted(false);
        await sl.reset();
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: AmoraLivApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(OnboardingScreen), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('onboarding_skip_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(HomeShell), findsNothing);
      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.byType(BootSplashScreen), findsNothing);
      expect(find.byType(WelcomeAuthScreen), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Explore as Guest'), findsOneWidget);

      // Flush pending minimum splash timer in AmoraLivApp.
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'AmoraLivApp routes from onboarding Get Started to WelcomeAuthScreen (Sign In / Create Account / Explore as Guest)',
    (tester) async {
      await _setupAppTestHarness();
      addTearDown(() async {
        hydrateOnboardingCompleted(false);
        await sl.reset();
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: AmoraLivApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final nextFinder = find.byKey(const ValueKey('onboarding_next_button'));
      await tester.tap(nextFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      await tester.tap(nextFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      await tester.tap(find.byKey(const ValueKey('onboarding_get_started_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(BootSplashScreen), findsNothing);
      expect(find.byType(WelcomeAuthScreen), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Explore as Guest'), findsOneWidget);
      expect(find.byType(HomeShell), findsNothing);

      // Flush pending minimum splash timer in AmoraLivApp.
      await tester.pump(const Duration(seconds: 6));
    },
  );

  test('Dev session sign-in persists kDevSessionKey and signOut clears it', () async {
    SharedPreferences.setMockInitialValues({});
    AuthRepository.hydrateDevSession(false);

    final authRepo = AuthRepository(_FakeAppwriteService());
    await authRepo.signInWithPassword(
      email: 'dev@amoraliv.com',
      password: 'password123',
    );
    await Future<void>.delayed(Duration.zero);
    expect(AuthRepository.isDevSession, isTrue);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(kDevSessionKey), isTrue);

    // Simulate Hot Restart hydration from SharedPreferences.
    AuthRepository.hydrateDevSession(false);
    expect(AuthRepository.isDevSession, isFalse);
    AuthRepository.hydrateDevSession(prefs.getBool(kDevSessionKey) ?? false);
    expect(AuthRepository.isDevSession, isTrue);

    await authRepo.signOut();
    await Future<void>.delayed(Duration.zero);
    expect(AuthRepository.isDevSession, isFalse);
    expect(prefs.getBool(kDevSessionKey), isFalse);
  });

  testWidgets(
    'Hot Restart keeps user on HomeShell after Explore as Guest until Logout',
    (tester) async {
      await _setupAppTestHarness();
      addTearDown(() async {
        AuthRepository.hydrateDevSession(false);
        hydrateGuestSession(false);
        hydrateOnboardingCompleted(false);
        await sl.reset();
      });

      // Step 1: User finishes onboarding and taps Explore as Guest.
      await tester.pumpWidget(
        const ProviderScope(
          child: AmoraLivApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.byKey(const ValueKey('onboarding_skip_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(WelcomeAuthScreen), findsOneWidget);

      await tester.tap(find.text('Explore as Guest'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 6));

      expect(find.byType(HomeShell), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(kGuestSessionKey), isTrue);
      expect(prefs.getBool(kOnboardingCompletedKey), isTrue);

      // Tear down first tree cleanly before simulating a fresh Hot Restart isolate.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();

      // Step 2: Simulate Hot Restart hydrating from SharedPreferences.
      hydrateOnboardingCompleted(prefs.getBool(kOnboardingCompletedKey) ?? false);
      hydrateGuestSession(prefs.getBool(kGuestSessionKey) ?? false);

      await tester.pumpWidget(
        const ProviderScope(
          child: AmoraLivApp(),
        ),
      );
      await tester.pump();
      // Pass boot splash duration -> should restore HomeShell directly, NOT WelcomeAuthScreen.
      await tester.pump(const Duration(seconds: 6));

      expect(find.byType(HomeShell), findsOneWidget);
      expect(find.byType(WelcomeAuthScreen), findsNothing);

      // Step 3: Explicit Logout clears guest persistence.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(HomeShell)),
      );
      container.read(isAuthenticatedProvider.notifier).clear();
      container.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.none);
      await tester.pump();

      expect(find.byType(WelcomeAuthScreen), findsOneWidget);
      expect(prefs.getBool(kGuestSessionKey), isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    },
  );

  testWidgets(
    'FeedScreen loads home grid instead of "Could not load the feed" or "Create post" when fetchHome fails',
    (tester) async {
      await _setupAppTestHarness();
      addTearDown(() async {
        await sl.reset();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            socialRepositoryProvider.overrideWithValue(_FakeSocialRepository()),
            walletRepositoryProvider.overrideWithValue(_FakeWalletRepository()),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: FeedScreen(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Could not load the feed. Pull to retry.'), findsNothing);
      expect(find.text('Create post'), findsNothing);
      expect(find.byIcon(Icons.remove_red_eye_outlined), findsWidgets);
    },
  );
}
