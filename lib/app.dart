import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/di/injector.dart';
import 'core/push/push_service.dart';
import 'features/leaderboard/data/leaderboard_repository.dart';
import 'features/social/data/social_repository.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/auth/presentation/boot_splash_screen.dart';
import 'main.dart' show navigatorKey;
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/presentation/auth_providers.dart';
import 'features/auth/presentation/welcome_auth_screen.dart';
import 'features/auth/presentation/register_screen.dart';
import 'features/auth/presentation/sign_in_screen.dart';
import 'features/auth/presentation/verification_screen.dart';
import 'features/auth/presentation/phone_verify_screen.dart';
import 'features/auth/presentation/forgot_password_email_screen.dart';
import 'features/auth/presentation/forgot_password_otp_screen.dart';
import 'features/auth/presentation/reset_password_screen.dart';
import 'features/auth/presentation/profile_step1_screen.dart';
import 'features/auth/presentation/profile_step2_screen.dart';
import 'features/auth/presentation/profile_step3_screen.dart';
import 'features/auth/presentation/profile_complete_screen.dart';
import 'features/home/presentation/home_shell.dart';
import 'features/live/presentation/live_mini_player_service.dart'
    show livePipRouteObserver;
import 'features/profile/data/profile_repository.dart';
import 'features/profile/presentation/qr_code_screen.dart' show qrCodeRouteObserver;

part 'app.g.dart';

const kOnboardingCompletedKey = 'amoraliv_onboarding_completed';
const kGuestSessionKey = 'amoraliv_guest_session';

/// Seeded from SharedPreferences in [main] before the first frame.
bool _onboardingHydratedValue = false;
bool _guestHydratedValue = false;

void hydrateOnboardingCompleted(bool value) {
  _onboardingHydratedValue = value;
}

void hydrateGuestSession(bool value) {
  _guestHydratedValue = value;
}

Future<void> _persistGuestSession(bool value) async {
  _guestHydratedValue = value;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(kGuestSessionKey, value);
  } catch (_) {}
}

// A simple Riverpod notifier to verify state management is working.
@riverpod
class AppGreeting extends _$AppGreeting {
  @override
  String build() => 'Welcome to AmoraLiv';

  void updateGreeting(String newGreeting) {
    state = newGreeting;
  }
}

/// Shown once. After skip/finish it never returns — even if the user is logged out.
@Riverpod(keepAlive: true)
class OnboardingCompleted extends _$OnboardingCompleted {
  @override
  bool build() => _onboardingHydratedValue;

  Future<void> complete() async {
    state = true;
    _onboardingHydratedValue = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kOnboardingCompletedKey, true);
    } catch (_) {}
  }
}

// Track auth selection bypass state
@Riverpod(keepAlive: true)
class IsAuthenticated extends _$IsAuthenticated {
  @override
  bool build() => false;

  void authenticate() {
    state = true;
    // Re-bind FCM to this account (clears the token from any previous user).
    PushService.instance.bindCurrentUser().catchError((_) {});
    unawaited(sl<SocialRepository>().prefetchHome());
    // Leaderboard is a secondary tab. Wait so it does not fight the home feed.
    unawaited(
      Future<void>.delayed(const Duration(seconds: 4), () {
        return sl<LeaderboardRepository>().prefetch();
      }),
    );
  }

  void clear() {
    state = false;
    unawaited(_persistGuestSession(false));
    sl<ProfileRepository>().forgetMine();
  }
}

// Track registration wizard steps
enum RegistrationStep {
  none,
  signIn,
  register,
  verify,
  phoneVerify,
  forgotEmail,
  forgotOtp,
  forgotReset,
  profileStep1,
  profileStep2,
  profileStep3,
  profileComplete,
  kyc,
  completed,
}

@Riverpod(keepAlive: true)
class RegistrationStepFlow extends _$RegistrationStepFlow {
  @override
  RegistrationStep build() => RegistrationStep.none;

  void setStep(RegistrationStep step) {
    state = step;
  }
}

enum _SessionBoot { guest, home, resumeProfile, resumePhoneVerify }

final _sessionBootstrapProvider = FutureProvider<_SessionBoot>((ref) async {
  if (_guestHydratedValue && !AuthRepository.isDevSession) {
    return _SessionBoot.home;
  }
  try {
    final me = await sl<AuthRepository>().currentUser();
    if (me == null) return _SessionBoot.guest;
    final profile = await sl<ProfileRepository>().loadMyProfile();
    if (profile != null) {
      return _SessionBoot.home;
    }
    // Signed in, no profile yet — finish phone verify if needed.
    if (me.phone.trim().isEmpty) {
      return _SessionBoot.resumePhoneVerify;
    }
    return _SessionBoot.resumeProfile;
  } catch (_) {
    return _SessionBoot.guest;
  }
});

class AmoraLivApp extends ConsumerStatefulWidget {
  const AmoraLivApp({super.key});

  @override
  ConsumerState<AmoraLivApp> createState() => _AmoraLivAppState();
}

class _AmoraLivAppState extends ConsumerState<AmoraLivApp> {
  bool _hydrated = false;
  bool _minSplashElapsed = false;
  bool _fromOnboarding = false;

  @override
  void initState() {
    super.initState();
    // Ensure normal system brightness on cold launch or Hot Restart
    // (in case a previous session restarted while My Amora Code was open).
    unawaited(
      const MethodChannel('com.amoraliv.app/pip')
          .invokeMethod('restoreBrightness')
          .catchError((_) {}),
    );
    Future<void>.delayed(const Duration(milliseconds: 5200), () {
      if (mounted) setState(() => _minSplashElapsed = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    // Bootstrap once from any existing Appwrite session.
    ref.listen<AsyncValue<_SessionBoot>>(_sessionBootstrapProvider, (_, next) {
      next.when(
        data: (boot) {
          // Only auto-restore a background session for returning users;
          // finishing the onboarding carousel must land on WelcomeAuthScreen.
          if (ref.read(onboardingCompletedProvider) && !_fromOnboarding) {
            switch (boot) {
              case _SessionBoot.home:
                ref.read(isAuthenticatedProvider.notifier).authenticate();
                ref
                    .read(registrationStepFlowProvider.notifier)
                    .setStep(RegistrationStep.completed);
              case _SessionBoot.resumeProfile:
                ref
                    .read(registrationStepFlowProvider.notifier)
                    .setStep(RegistrationStep.profileStep1);
              case _SessionBoot.resumePhoneVerify:
                ref
                    .read(registrationStepFlowProvider.notifier)
                    .setStep(RegistrationStep.phoneVerify);
              case _SessionBoot.guest:
                break;
            }
          }
          if (mounted && !_hydrated) setState(() => _hydrated = true);
        },
        error: (_, _) {
          if (mounted && !_hydrated) setState(() => _hydrated = true);
        },
        loading: () {},
      );
    });
    final sessionBoot = ref.watch(_sessionBootstrapProvider);

    final isOnboardingCompleted = ref.watch(onboardingCompletedProvider);
    final isAuthenticated = ref.watch(isAuthenticatedProvider);
    final currentRegStep = ref.watch(registrationStepFlowProvider);

    Widget getHomeScreen() {
      if (!isOnboardingCompleted) {
        return OnboardingScreen(
          onFinished: () {
            if (!_fromOnboarding && mounted) {
              setState(() => _fromOnboarding = true);
            }
            ref.read(onboardingCompletedProvider.notifier).complete();
          },
        ); // Persisted — will not show again after skip/finish.
      }

      // Don't flash Welcome / Sign in while we restore an existing session.
      if (!_fromOnboarding &&
          (!_hydrated || sessionBoot.isLoading || !_minSplashElapsed)) {
        return const BootSplashScreen();
      }

      // Wizard steps always win — never jump to Home/Welcome mid-registration
      // just because an Appwrite session was created after OTP.
      switch (currentRegStep) {
        case RegistrationStep.none:
          if (isAuthenticated) {
            return const HomeShell();
          }
          return WelcomeAuthScreen(
            onSignIn: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.signIn);
            },
            onCreateAccount: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.register);
            },
            onGuest: () {
              unawaited(_persistGuestSession(true));
              ref.read(isAuthenticatedProvider.notifier).authenticate();
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.completed);
            },
          );
        case RegistrationStep.signIn:
          return SignInScreen(
            onBack: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.none);
            },
            onSignedIn: () {
              Future<void>(() async {
                final profile = await sl<ProfileRepository>().loadMyProfile();
                if (profile != null) {
                  ref
                      .read(registrationStepFlowProvider.notifier)
                      .setStep(RegistrationStep.completed);
                  ref.read(isAuthenticatedProvider.notifier).authenticate();
                  return;
                }
                final me = await sl<AuthRepository>().currentUser();
                if (me == null || me.phone.trim().isEmpty) {
                  ref
                      .read(registrationStepFlowProvider.notifier)
                      .setStep(RegistrationStep.phoneVerify);
                  return;
                }
                ref
                    .read(registrationStepFlowProvider.notifier)
                    .setStep(RegistrationStep.profileStep1);
              });
            },
            onCreateAccount: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.register);
            },
            onForgotPassword: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.forgotEmail);
            },
          );
        case RegistrationStep.register:
          return RegisterScreen(
            onBack: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.none);
            },
            onRegister: () {
              final draft = ref.read(registrationDraftProvider);
              if (draft.resumeProfileWithoutOtp) {
                Future<void>(() async {
                  final profile = await sl<ProfileRepository>().loadMyProfile();
                  if (profile != null) {
                    ref
                        .read(registrationStepFlowProvider.notifier)
                        .setStep(RegistrationStep.completed);
                    ref.read(isAuthenticatedProvider.notifier).authenticate();
                    return;
                  }
                  final me = await sl<AuthRepository>().currentUser();
                  final phoneOk = draft.phoneVerified ||
                      (me?.phone.trim().isNotEmpty ?? false);
                  ref.read(registrationStepFlowProvider.notifier).setStep(
                        phoneOk
                            ? RegistrationStep.profileStep1
                            : RegistrationStep.phoneVerify,
                      );
                });
                return;
              }
              ref
                  .read(registrationStepFlowProvider.notifier)
                  .setStep(RegistrationStep.verify);
            },
            onSignIn: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.signIn);
            },
          );
        case RegistrationStep.verify:
          return VerificationScreen(
            onVerify: () {
              // Stay in wizard — phone verify next.
              ref
                  .read(registrationStepFlowProvider.notifier)
                  .setStep(RegistrationStep.phoneVerify);
            },
            onChangeMobileNumber: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.register);
            },
          );
        case RegistrationStep.phoneVerify:
          return PhoneVerifyScreen(
            onVerified: () {
              ref
                  .read(registrationStepFlowProvider.notifier)
                  .setStep(RegistrationStep.profileStep1);
            },
            onChangeNumber: () {
              ref
                  .read(registrationStepFlowProvider.notifier)
                  .setStep(RegistrationStep.register);
            },
          );
        case RegistrationStep.forgotEmail:
          return ForgotPasswordEmailScreen(
            onBack: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.signIn);
            },
            onCodeSent: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.forgotOtp);
            },
          );
        case RegistrationStep.forgotOtp:
          return ForgotPasswordOtpScreen(
            onVerified: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.forgotReset);
            },
            onChangeEmail: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.forgotEmail);
            },
          );
        case RegistrationStep.forgotReset:
          return ResetPasswordScreen(
            onDone: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.signIn);
            },
          );
        case RegistrationStep.profileStep1:
          return ProfileStep1Screen(
            onBack: () {
              ref
                  .read(registrationStepFlowProvider.notifier)
                  .setStep(RegistrationStep.phoneVerify);
            },
            onNext: () {
              ref
                  .read(registrationStepFlowProvider.notifier)
                  .setStep(RegistrationStep.completed);
              ref.read(isAuthenticatedProvider.notifier).authenticate();
            },
          );
        case RegistrationStep.profileStep2:
          return ProfileStep2Screen(
            onBack: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.profileStep1);
            },
            onNext: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.profileStep3);
            },
            onSkip: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.profileStep3);
            },
          );
        case RegistrationStep.profileStep3:
          return ProfileStep3Screen(
            onBack: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.profileStep2);
            },
            onNext: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.profileComplete);
            },
            onSkip: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.profileComplete);
            },
          );
        case RegistrationStep.profileComplete:
          return ProfileCompleteScreen(
            onFinished: () {
              ref.read(registrationStepFlowProvider.notifier).setStep(RegistrationStep.completed);
              ref.read(isAuthenticatedProvider.notifier).authenticate();
            },
          );
        case RegistrationStep.kyc:
        case RegistrationStep.completed:
          return const HomeShell();
      }
    }

    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'AmoraLiv',
      navigatorKey: navigatorKey,
      navigatorObservers: [qrCodeRouteObserver, livePipRouteObserver],
      debugShowCheckedModeBanner: false,
      scrollBehavior: const SmoothScrollBehavior(),
      themeMode: themeMode,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      home: getHomeScreen(),
    );
  }
}

/// Global smooth physics for bouncy, fluid momentum scrolling across the entire app
class SmoothScrollBehavior extends MaterialScrollBehavior {
  const SmoothScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics(
      parent: AlwaysScrollableScrollPhysics(),
    );
  }

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

class PlaceholderScreen extends ConsumerWidget {
  const PlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final greeting = ref.watch(appGreetingProvider);

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo placeholder utilizing a container with a modern gradient
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.brandPrimary, AppColors.brandSecondary, AppColors.brandAccent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFA22CC).withValues(alpha: 0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.hearing, size: 48, color: Colors.white),
              ),
              const SizedBox(height: 32),
              Text(
                'AmoraLiv',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                greeting,
                style: TextStyle(color: Colors.grey[400], fontSize: 16),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              // Button to update state, proving state management functions
              ElevatedButton.icon(
                onPressed: () {
                  ref
                      .read(appGreetingProvider.notifier)
                      .updateGreeting('Empowering Team Teqrix • Active');
                },
                icon: const Icon(Icons.bolt, size: 18),
                label: const Text('Initialize System'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
