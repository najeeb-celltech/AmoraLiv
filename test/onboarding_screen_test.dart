import 'package:amoraliv/app.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/auth/data/auth_repository.dart';
import 'package:amoraliv/features/auth/presentation/boot_splash_screen.dart';
import 'package:amoraliv/features/auth/presentation/welcome_auth_screen.dart';
import 'package:amoraliv/features/home/presentation/home_shell.dart';
import 'package:amoraliv/features/onboarding/presentation/onboarding_screen.dart';
import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeGuestAuthRepository extends Fake implements AuthRepository {
  @override
  Future<models.User?> currentUser() async => null;
}

Future<void> _setupAppTestHarness() async {
  SharedPreferences.setMockInitialValues({});
  await sl.reset();
  configureDependencies();
  sl.unregister<AuthRepository>();
  sl.registerSingleton<AuthRepository>(_FakeGuestAuthRepository());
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
}
