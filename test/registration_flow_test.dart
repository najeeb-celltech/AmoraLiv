import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amoraliv/app.dart';
import 'package:amoraliv/features/auth/presentation/auth_providers.dart';
import 'package:amoraliv/features/profile/data/profile_repository.dart';

class _FakeProfileRepository extends Fake implements ProfileRepository {
  @override
  Future<void> upsertProfileAndWallet({
    required ProfileDraft draft,
    required String displayName,
    String? phone,
    String? whatsapp,
    bool phoneVerified = false,
    String? referredByCode,
  }) async {}
}

void main() {
  testWidgets('Registration and single-page profile flow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 1600);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(360, 1600));
    await tester.pump();

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(_FakeProfileRepository()),
        ],
        child: const AmoraLivApp(),
      ),
    );

    expect(find.text('Meet People Who Matter'), findsOneWidget);

    await tester.tap(find.text('SKIP'));
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);

    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Full Name'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Enter Your Name'), 'John Doe');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter Your Email Or Mobile Number'),
      'john@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'password123');
    // Mobile is required after password (no confirm-password field).
    await tester.enterText(find.byType(TextFormField).at(3), '9876543210');
    await tester.pump();

    final registerButton = find.widgetWithText(ElevatedButton, 'Create Account');
    await tester.ensureVisible(registerButton);
    await tester.tap(registerButton);
    await tester.pumpAndSettle();

    // OTP screen (network may keep us here in widget tests — jump via step flow if needed)
    if (find.text('Verify Your Account').evaluate().isNotEmpty) {
      // Drive the remaining wizard from profile step directly when auth is unavailable.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AmoraLivApp)),
      );
      container.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.profileStep1);
      await tester.pumpAndSettle();
    }

    expect(find.text('Complete Your Profile'), findsOneWidget);
    expect(find.text('1/3'), findsNothing);
    expect(find.text('Add Profile Photo'), findsOneWidget);

    // Calendar DOB picker
    await tester.tap(find.text('Select date of birth'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Male'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tell us about yourself...'),
      'This is a premium dating bio for testing purposes.',
    );

    final occupationDropdown =
        find.widgetWithText(DropdownButtonFormField<String>, 'Select Your Occupation');
    await tester.ensureVisible(occupationDropdown);
    await tester.tap(occupationDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Software Engineer').last);
    await tester.pumpAndSettle();

    final educationDropdown =
        find.widgetWithText(DropdownButtonFormField<String>, 'Select Your Education');
    await tester.ensureVisible(educationDropdown);
    await tester.tap(educationDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bachelor\'s Degree').last);
    await tester.pumpAndSettle();

    final completeButton = find.widgetWithText(ElevatedButton, 'Complete & Continue');
    await tester.ensureVisible(completeButton);
    await tester.tap(completeButton);
    await tester.pumpAndSettle();

    // Skips interests / preferences / success → home
    expect(find.text('Interest Categories'), findsNothing);
    expect(find.text('Profile Complete'), findsNothing);
  });
}
