import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:amoraliv/features/live/presentation/go_live_preparation_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const permissionChannel = MethodChannel('flutter.baseflow.com/permissions/methods');

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, (call) async {
      if (call.method == 'requestPermissions') {
        final perms = (call.arguments as List).cast<int>();
        // PermissionStatus.granted.index == 1
        return {for (final p in perms) p: 1};
      }
      if (call.method == 'checkPermissionStatus') {
        return 1;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(permissionChannel, null);
  });

  testWidgets(
    'GoLivePreparationScreen renders without horizontal overflow on narrow phones and across all modes',
    (tester) async {
      final overflowErrors = <FlutterErrorDetails>[];
      final previousOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exceptionAsString().contains('overflowed')) {
          overflowErrors.add(details);
        }
        previousOnError?.call(details);
      };
      addTearDown(() => FlutterError.onError = previousOnError);

      for (final width in [360.0, 320.0]) {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1.15),
                ),
                child: child!,
              ),
              home: const GoLivePreparationScreen(),
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('Premium'), findsOneWidget);
        expect(find.text('Go Live'), findsOneWidget);
        expect(find.text('Party'), findsOneWidget);
        expect(find.text('Audio'), findsOneWidget);

        // Switch through every mode pill to ensure none trigger right overflow when selected
        for (final mode in ['Premium', 'Party', 'Audio', 'Go Live']) {
          await tester.tap(find.text(mode));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
        }

        // Flush the 4-second alert timer inside GoLivePreparationScreen.initState
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      expect(overflowErrors, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
