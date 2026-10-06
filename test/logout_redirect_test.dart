import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum RegistrationStep {
  none,
  signIn,
  register,
  completed,
}

final isAuthenticatedProvider = StateProvider<bool>((ref) => true);
final registrationStepFlowProvider = StateProvider<RegistrationStep>((ref) => RegistrationStep.completed);

class TestApp extends ConsumerWidget {
  const TestApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuth = ref.watch(isAuthenticatedProvider);
    final step = ref.watch(registrationStepFlowProvider);

    Widget home;
    if (step == RegistrationStep.none && !isAuth) {
      home = const Scaffold(body: Center(child: Text('Introduction Page')));
    } else {
      home = Scaffold(
        body: Center(
          child: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).push(
                  MaterialPageRoute(
                    builder: (pCtx) => Scaffold(
                      body: Center(
                        child: ElevatedButton(
                          onPressed: () {
                            // Logout action
                            ref.read(isAuthenticatedProvider.notifier).state = false;
                            ref.read(registrationStepFlowProvider.notifier).state = RegistrationStep.none;
                            Navigator.of(pCtx).popUntil((route) => route.isFirst);
                          },
                          child: const Text('Log Out'),
                        ),
                      ),
                    ),
                  ),
                );
              },
              child: const Text('Open Settings'),
            ),
          ),
        ),
      );
    }

    return MaterialApp(home: home);
  }
}

void main() {
  testWidgets('Logout pops stack and shows Introduction Page', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: TestApp(),
      ),
    );

    expect(find.text('Open Settings'), findsOneWidget);
    expect(find.text('Introduction Page'), findsNothing);

    // Push settings screen
    await tester.tap(find.text('Open Settings'));
    await tester.pumpAndSettle();

    expect(find.text('Log Out'), findsOneWidget);

    // Tap Log Out
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();

    // Verify it popped and shows Introduction Page!
    expect(find.text('Introduction Page'), findsOneWidget);
    expect(find.text('Open Settings'), findsNothing);
    expect(find.text('Log Out'), findsNothing);
  });
}
