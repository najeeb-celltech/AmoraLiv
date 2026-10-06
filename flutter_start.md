# 🚀 Project Initiation & Baseline Specification
**Project:** amoraliv   
**Target Group:** Team Teqrix  
**Date:** July 15, 2026 

---

## 1. Core Identity & Branding
This section defines the foundational metadata required to register the app in the respective ecosystem stores and on client devices.

*   **App Name (Display Name):** AmoraLiv 

*   **Package Name / Bundle Identifier:** 'com.amoraliv.app'  
*   **Target Platforms:**
    *   [ ] Android
    *   [ ] iOS


---

## 2. Technical Environment & SDK Versioning
To minimize "works on my machine" issues within the Anti-Gravity Team, the following baseline environment is specified:

*   **Flutter SDK Version:** `^3.22.0` (or latest Stable LTS)
*   **Dart SDK Version:** `^3.4.0`
*   **Initial App Version:** `1.0.0+1` (Version Name + Build Number)
*   **Platform Minimum Requirements:**
    *   **Android:** Min SDK `21` (Android 5.0) | Target SDK `34` (Android 14)
    *   **iOS:** Deployment Target `iOS 13.0` (or `iOS 14.0` for modern Swift/SwiftUI integration compatibility)

---

## 3. Recommended Project Architecture & Dependencies
To ensure scalability and clean code separation across the team, the following structures are recommended for the initial implementation:

### Directory Layout (Feature-First Pattern)
```text
lib/
│
├── main.dart                 # Application entry point (multi-environment setup)
├── app.dart                  # Material/Cupertino App initialization configuration
│
├── core/                     # Shared utilities, themes, networks, and blocks
│   ├── constants/            # Global constants (assets, colors, dimensions)
│   ├── network/              # API clients (Dio/Http wrappers)
│   ├── theme/                # Global light/dark ThemeData specifications
│   └── utils/                # Helper functions, extensions, and validators
│
└── features/                 # Modular feature domains
    ├── auth/                 # Example feature: Authentication
    │   ├── data/             # Models, Repositories implementations, Data sources
    │   ├── domain/           # Entities, Repository interfaces, Use-cases
    │   └── presentation/     # UI Widgets, Pages, State Controllers/Blocs
    └── dashboard/            # Example feature: Dashboard UI & Logic
```

### Essential Initial Dependencies (`pubspec.yaml` snippet)
```yaml
dependencies:
  flutter:
    sdk: flutter

  # State Management & DI
  flutter_bloc: ^8.1.3        # Or provider / riverpod based on team preference
  get_it: ^7.6.0              # Service Locator for Dependency Injection

  # Networking & Data
  dio: ^5.4.3                 # Robust HTTP client
  json_annotation: ^4.8.1     # Declarative JSON serialization

dev_dependencies:
  flutter_test:
    sdk: flutter

  # Code Generation & Automation
  build_runner: ^2.4.9
  json_serializable: ^6.7.1
  flutter_launcher_icons: ^0.13.1 # Automated App Icon Generation
  flutter_native_splash: ^2.4.0  # Automated Native Splash Screen
```

---

## 4. Configuration & Multi-Environment Infrastructure
The Anti-Gravity Team should implement compilation compile-time environments using **Flutter Flavors** or `--dart-define-from-file` configurations.

*   **Environments Matrix:**
    *   **Development (`dev`):** Local sandboxed backend, strict logging enabled.
    *   **Staging (`staging`):** Mirror of the production system using production-like infrastructure for QA.
    *   **Production (`prod`):** Live environment with maximized obfuscation and production API credentials.

---

## 5. Asset Pipeline & Design Tokens : Create assets folders and sub folders
Please ensure all visual assets are compressed and added to the correct paths before configuring `pubspec.yaml`.

| Asset Type | Standard Specification | Repository Path Placement | Status |
| :--- | :--- | :--- | :--- |
| **App Icon Master** | 1024x1024 px PNG (No Alpha) | `assets/branding/icon_master.png` | [ ] Pending |
| **Splash Vector** | SVG or high-res transparent PNG | `assets/branding/splash_logo.png` | [ ] Pending |
| **Figma Tokens** | Typography, Colors, Components | [Insert Design System Link Here] | [ ] Pending |

---

## 6. Action Items for the Anti-Gravity Team
- [ ] Initialize git repository and set up a robust `.gitignore` tailored for Flutter/Dart.
- [ ] Configure `flutter_launcher_icons` and run `dart run flutter_launcher_icons`.
- [ ] Establish initial linting rules within `analysis_options.yaml` (highly recommend `package:flutter_lints` or `very_good_analysis`).
