import 'package:appwrite/models.dart' as models;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:amoraliv/core/appwrite/appwrite_service.dart';
import 'package:amoraliv/core/di/injector.dart';
import 'package:amoraliv/features/profile/presentation/edit_profile_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/path_provider'),
    (MethodCall methodCall) async => '.',
  );

  final dummyProfile = models.Document(
    $id: 'profile_123',
    $collectionId: 'profiles',
    $databaseId: 'default',
    $createdAt: '2026-01-01',
    $updatedAt: '2026-01-01',
    $permissions: [],
    data: {
      'authId': 'user_123',
      'displayName': 'Buzzy Koala',
      'username': 'buzzykoala-126472',
      'gender': 'Male',
      'bio': 'Exploring the world with music.',
      'avatarFileId': '',
    },
  );

  setUpAll(() {
    if (!sl.isRegistered<AppwriteService>()) {
      sl.registerSingleton<AppwriteService>(AppwriteService());
    }
  });

  testWidgets('EditProfileScreen renders all sections matching reference', (tester) async {
    tester.view.physicalSize = const Size(400, 950);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(400, 950));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: EditProfileScreen(profile: dummyProfile),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Header
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    // Verify Hero Action buttons (Upload & Generate) are removed
    expect(find.text('Upload'), findsNothing);
    expect(find.text('Generate'), findsNothing);

    // Verify Avatar Camera Icon
    expect(find.byIcon(Icons.camera_alt), findsOneWidget);

    // Verify Form Fields
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Buzzy Koala'), findsOneWidget);
    expect(find.text('About Me'), findsOneWidget);
    expect(find.text('Nickname'), findsOneWidget);
    expect(find.text('buzzykoala-126472'), findsOneWidget);
    expect(find.text('Gender'), findsOneWidget);
    expect(find.text('Male'), findsOneWidget);
    expect(find.text('Date of Birth'), findsOneWidget);
    expect(find.text('Match Preferences'), findsOneWidget);
    expect(find.text('My Languages'), findsOneWidget);
  });

  testWidgets('Tapping Gender opens GENDER bottom sheet with Set button', (tester) async {
    tester.view.physicalSize = const Size(400, 950);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(400, 950));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: EditProfileScreen(profile: dummyProfile),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Gender row
    await tester.tap(find.text('Gender'));
    await tester.pumpAndSettle();

    // Verify bottom sheet title and options
    expect(find.text('GENDER'), findsOneWidget);
    expect(find.text('Female'), findsOneWidget);
    expect(find.text('Set'), findsOneWidget);

    // Select Female
    await tester.tap(find.text('Female'));
    await tester.pumpAndSettle();

    // Tap Set button
    await tester.tap(find.text('Set'));
    await tester.pumpAndSettle();

    // Sheet should close and display updated gender
    expect(find.text('GENDER'), findsNothing);
    expect(find.text('Female'), findsOneWidget);
  });

  testWidgets('Tapping Nickname opens EDIT NICKNAME bottom sheet with Save button', (tester) async {
    tester.view.physicalSize = const Size(400, 950);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(400, 950));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: EditProfileScreen(profile: dummyProfile),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Nickname row
    await tester.tap(find.text('Nickname'));
    await tester.pumpAndSettle();

    // Verify EDIT NICKNAME sheet contents
    expect(find.text('EDIT NICKNAME'), findsOneWidget);
    expect(find.text('You can change your nickname again in 90 days'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);

    // Tap Save
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('EDIT NICKNAME'), findsNothing);
  });

  testWidgets('Tapping My Languages opens My Languages bottom sheet with Save button', (tester) async {
    tester.view.physicalSize = const Size(400, 950);
    tester.view.devicePixelRatio = 1.0;
    await tester.binding.setSurfaceSize(const Size(400, 950));

    addTearDown(() async {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: EditProfileScreen(profile: dummyProfile),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Scroll down to reveal My Languages if needed
    await tester.drag(find.text('Name'), const Offset(0, -200));
    await tester.pumpAndSettle();

    // Tap My Languages row
    await tester.tap(find.text('My Languages'));
    await tester.pumpAndSettle();

    // Verify My Languages sheet
    expect(find.text('My Languages'), findsWidgets);
    expect(find.text('English'), findsWidgets);
    expect(find.text('العربية'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);

    // Tap Save
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('العربية'), findsNothing);
  });
}
