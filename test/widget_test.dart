import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amoraliv/app.dart';

class MockOnboardingCompleted extends OnboardingCompleted {
  @override
  bool build() => true;
}

class MockIsAuthenticated extends IsAuthenticated {
  @override
  bool build() => true;
}

void main() {
  testWidgets('Greeting state smoke test (bypassing onboarding & auth selection)', (WidgetTester tester) async {
    // Build our app and override both onboarding status and auth status to true.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingCompletedProvider.overrideWith(() => MockOnboardingCompleted()),
          isAuthenticatedProvider.overrideWith(() => MockIsAuthenticated()),
        ],
        child: const AmoraLivApp(),
      ),
    );

    // Verify that our greeting starts at 'Welcome to AmoraLiv'.
    expect(find.text('Welcome to AmoraLiv'), findsOneWidget);
    expect(find.text('Empowering Team Teqrix • Active'), findsNothing);

    // Tap the 'Initialize System' button and trigger a frame.
    await tester.tap(find.text('Initialize System'));
    await tester.pump();

    // Verify that the greeting has updated.
    expect(find.text('Welcome to AmoraLiv'), findsNothing);
    expect(find.text('Empowering Team Teqrix • Active'), findsOneWidget);
  });

  testWidgets('Onboarding & Auth Selection flow smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: AmoraLivApp(),
      ),
    );

    // Verify page 1 content
    expect(find.textContaining('Rooms light up around you'), findsOneWidget);
    expect(find.text('SKIP'), findsOneWidget);

    // Go to page 2
    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // Verify page 2 content
    expect(find.textContaining('Cheer with coins'), findsOneWidget);
    expect(find.text('SKIP'), findsOneWidget);

    // Go to page 3
    await tester.tap(find.text('Next'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // Verify page 3 content (SKIP is hidden, Get Started is visible)
    expect(find.textContaining('Go live, host voice rooms'), findsOneWidget);
    expect(find.text('SKIP'), findsNothing);
    expect(find.text('Get Started'), findsOneWidget);

    // Tap Get Started
    await tester.tap(find.text('Get Started'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Verify transition to WelcomeAuthScreen
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);

    // Tap Sign In to go to sign-in screen
    await tester.tap(find.text('Sign In'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Forgot Password?'), findsOneWidget);
  });
}
