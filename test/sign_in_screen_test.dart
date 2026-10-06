import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amoraliv/features/auth/presentation/sign_in_screen.dart';

void main() {
  testWidgets('SignInScreen renders exact updated UI and handles actions', (tester) async {
    bool backed = false;
    bool forgot = false;
    bool createAccount = false;

    // Set mobile phone viewport size
    tester.view.physicalSize = const Size(412 * 2.5, 915 * 2.5);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: SignInScreen(
            onBack: () => backed = true,
            onSignedIn: () {},
            onCreateAccount: () => createAccount = true,
            onForgotPassword: () => forgot = true,
          ),
        ),
      ),
    );

    // 1. Verify Amora logo on top of login section
    final amoraIconFinder = find.byWidgetPredicate(
      (w) => w is Image && (w.image is AssetImage) && (w.image as AssetImage).assetName == 'assets/branding/amoraliv_icon_trans.png',
    );
    expect(amoraIconFinder, findsOneWidget);

    final amoraTextFinder = find.byWidgetPredicate(
      (w) => w is Image && (w.image is AssetImage) && (w.image as AssetImage).assetName == 'assets/branding/amoraliv_text_black.png',
    );
    expect(amoraTextFinder, findsOneWidget);

    // 2. Verify Username or Email field
    expect(find.text('Username or Email'), findsOneWidget);
    expect(find.text('Type your username or email'), findsOneWidget);

    // 3. Verify Password field
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Type your password'), findsOneWidget);

    // 4. Verify Forgot password & LOGIN
    expect(find.text('Forgot password?'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);

    // 5. Verify "Or Sign Up Using" is removed
    expect(find.text('Or Sign Up Using'), findsNothing);

    // 6. Verify Sign Up link is present
    expect(find.textContaining('Sign Up'), findsOneWidget);

    // 7. Verify icons
    expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);

    // 8. Verify back button interaction
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    expect(backed, isTrue);

    // 9. Verify Forgot password interaction
    await tester.tap(find.text('Forgot password?'));
    expect(forgot, isTrue);

    // 10. Verify Sign Up interaction
    final signUpFinder = find.textContaining('Sign Up');
    await tester.ensureVisible(signUpFinder);
    await tester.tap(signUpFinder);
    expect(createAccount, isTrue);

    // 11. Verify validation error on empty submit
    await tester.tap(find.text('LOGIN'));
    await tester.pump();
    expect(find.text('Please enter your username or email'), findsOneWidget);
  });
}
