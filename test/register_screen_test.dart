import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amoraliv/features/auth/presentation/register_screen.dart';

void main() {
  testWidgets('RegisterScreen renders updated UI and handles actions', (tester) async {
    bool backed = false;
    bool signedIn = false;

    // Set mobile phone viewport size
    tester.view.physicalSize = const Size(412 * 2.5, 915 * 2.5);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: RegisterScreen(
            onBack: () => backed = true,
            onRegister: () {},
            onSignIn: () => signedIn = true,
          ),
        ),
      ),
    );

    // 1. Verify Amora logo on top
    final amoraIconFinder = find.byWidgetPredicate(
      (w) => w is Image && (w.image is AssetImage) && (w.image as AssetImage).assetName == 'assets/branding/amoraliv_icon_trans.png',
    );
    expect(amoraIconFinder, findsOneWidget);

    final amoraTextFinder = find.byWidgetPredicate(
      (w) => w is Image && (w.image is AssetImage) && (w.image as AssetImage).assetName == 'assets/branding/amoraliv_text_black.png',
    );
    expect(amoraTextFinder, findsOneWidget);

    // 2. Verify all labels and fields
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Mobile Number'), findsOneWidget);
    expect(find.text('I have a different WhatsApp number'), findsOneWidget);
    expect(find.text('Referral Code (Optional)'), findsOneWidget);
    expect(find.text('CREATE ACCOUNT'), findsOneWidget);
    expect(find.textContaining('Sign In'), findsOneWidget);

    // 3. Verify back button interaction
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    expect(backed, isTrue);

    // 4. Verify toggle different WhatsApp
    expect(find.text('WhatsApp Number'), findsNothing);
    final checkbox = find.byType(CheckboxListTile);
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pump();
    expect(find.text('WhatsApp Number'), findsOneWidget);

    // 5. Verify Sign In link interaction
    final signInFinder = find.textContaining('Sign In');
    await tester.ensureVisible(signInFinder);
    await tester.tap(signInFinder);
    expect(signedIn, isTrue);

    // 6. Verify form validation on empty submit
    final submitBtn = find.text('CREATE ACCOUNT');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pump();
    expect(find.text('Please enter your name'), findsOneWidget);
  });
}
