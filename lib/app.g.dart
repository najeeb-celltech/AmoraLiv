// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$appGreetingHash() => r'8b5842da2777c743807e28a954ef1fdf0f55c484';

/// See also [AppGreeting].
@ProviderFor(AppGreeting)
final appGreetingProvider =
    AutoDisposeNotifierProvider<AppGreeting, String>.internal(
      AppGreeting.new,
      name: r'appGreetingProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$appGreetingHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$AppGreeting = AutoDisposeNotifier<String>;
String _$onboardingCompletedHash() =>
    r'be52ac7993f8098da8cd921c1755b436a0dca8ca';

/// Shown once. After skip/finish it never returns — even if the user is logged out.
///
/// Copied from [OnboardingCompleted].
@ProviderFor(OnboardingCompleted)
final onboardingCompletedProvider =
    NotifierProvider<OnboardingCompleted, bool>.internal(
      OnboardingCompleted.new,
      name: r'onboardingCompletedProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$onboardingCompletedHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$OnboardingCompleted = Notifier<bool>;
String _$isAuthenticatedHash() => r'53266008815a839f205a469c7b84d2cdf81502cc';

/// See also [IsAuthenticated].
@ProviderFor(IsAuthenticated)
final isAuthenticatedProvider =
    NotifierProvider<IsAuthenticated, bool>.internal(
      IsAuthenticated.new,
      name: r'isAuthenticatedProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$isAuthenticatedHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$IsAuthenticated = Notifier<bool>;
String _$registrationStepFlowHash() =>
    r'de91029fba3b72fcc559c5a8cdb22f23c76786a5';

/// See also [RegistrationStepFlow].
@ProviderFor(RegistrationStepFlow)
final registrationStepFlowProvider =
    NotifierProvider<RegistrationStepFlow, RegistrationStep>.internal(
      RegistrationStepFlow.new,
      name: r'registrationStepFlowProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$registrationStepFlowHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$RegistrationStepFlow = Notifier<RegistrationStep>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
