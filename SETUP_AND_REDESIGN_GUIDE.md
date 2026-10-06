# AmoraLiv Flutter App — Developer & UI Redesign Guide

Welcome to the **AmoraLiv** mobile application codebase. This project serves as the complete functional foundation containing all business logic, backend integrations, state management, native platform runner code, and assets.

---

## 1. Quick Start Guide

### Prerequisites
- **Flutter SDK:** `^3.22.0` (tested with Flutter 3.41.x / Dart 3.11.x)
- **Java:** JDK 17 or 21
- **Android SDK:** Min SDK 21 | Target SDK 34
- **iOS:** iOS 15.5+ deployment target, Xcode 15+
- **CocoaPods:** 1.16+

---

### Step 1: Install Flutter Dependencies
Run the following in the project root:
```bash
flutter pub get
```

### Step 2: Configure Environment Credentials (`dart_defines.json`)
The application uses compile-time environment flags defined via `--dart-define-from-file`.

1. Copy the example config:
   ```bash
   cp dart_defines.example.json dart_defines.json
   ```
2. Open `dart_defines.json` and fill in your actual credentials:
   ```json
   {
     "APPWRITE_ENDPOINT": "https://fra.cloud.appwrite.io/v1",
     "APPWRITE_PROJECT_ID": "your_appwrite_project_id",
     "APPWRITE_DATABASE_ID": "amora-db",
     "ZEGO_APP_ID": "your_zego_app_id",
     "ZEGO_APP_SIGN": "your_zego_app_sign",
     "RAZORPAY_KEY_ID": "your_razorpay_key_id"
   }
   ```

| Variable | Description |
| :--- | :--- |
| `APPWRITE_ENDPOINT` | Appwrite backend API endpoint |
| `APPWRITE_PROJECT_ID` | Your Appwrite project identifier |
| `APPWRITE_DATABASE_ID` | Appwrite database ID (default: `amora-db`) |
| `ZEGO_APP_ID` | ZEGOCLOUD App ID for live streaming & video calling |
| `ZEGO_APP_SIGN` | ZEGOCLOUD App Sign key |
| `RAZORPAY_KEY_ID` | Razorpay Key ID for coin package purchases |
| `ENABLE_PRIVATE_CALLS` | *(Optional)* Set to `true` to enable 1:1 calling (`false` by default) |

---

### Step 3: Configure Firebase Services
Firebase is used for Push Notifications (FCM) and Cloud Messaging.

1. **Android:**
   - Place your real `google-services.json` inside `android/app/` (refer to `android/app/google-services.example.json`).
2. **iOS:**
   - Place your real `GoogleService-Info.plist` inside `ios/Runner/` (refer to `ios/Runner/GoogleService-Info.example.plist`).
3. **FlutterFire CLI (Alternative):**
   - Run `flutterfire configure` to generate/update `lib/firebase_options.dart` automatically.

---

### Step 4: Setup iOS Pods
```bash
cd ios
pod install
cd ..
```
> **Note:** The Podfile automatically executes `patch_mlkit_sim.py` in `post_install` to resolve architecture slice compatibility on Apple Silicon iOS simulators.

---

### Step 5: Run the Application
Always run with the environment configuration file:
```bash
flutter run --dart-define-from-file=dart_defines.json
```

To run on a specific device:
```bash
flutter devices
flutter run -d <DEVICE_ID> --dart-define-from-file=dart_defines.json
```

---

## 2. Project Architecture & Feature Map

The codebase strictly follows a **Feature-First Architecture** with clear separation between business logic, data sources, and presentation:

```text
lib/
├── main.dart                      # Entry point, background handlers, initialization
├── app.dart                       # App widget, theme provider, auth & wizard routing
├── firebase_options.dart          # Firebase configuration options
│
├── core/                          # Cross-cutting utilities & infrastructure
│   ├── appwrite/                  # Appwrite client singleton & database helper
│   ├── constants/                 # App-wide constants & assets
│   ├── di/                        # GetIt dependency injection (`injector.dart`)
│   ├── env/                       # `AppEnv` environment accessors
│   ├── location/                  # Geolocation service
│   ├── moderation/                # Text & content moderation
│   ├── network/                   # Dio HTTP client wrapper & interceptors
│   ├── presence/                  # Realtime online presence manager
│   ├── push/                      # FCM Push notification listener & background handlers
│   ├── theme/                     # `AppTheme`, colors, typography, theme mode controller
│   ├── utils/                     # Formatters, date helpers, dialog helpers
│   └── widgets/                   # Common reusable UI components (buttons, text fields)
│
└── features/                      # Modular business domains
    ├── auth/                      # Authentication & Registration
    │   ├── data/                  # `AuthRepository`, `KycRepository`, local OCR
    │   └── presentation/          # Welcome, Sign-in, Register, OTP, Password Reset, Profile Wizard
    ├── home/                      # Main bottom navigation shell (`HomeShell`) & discovery
    ├── live/                      # Live Video Streaming (ZEGOCLOUD)
    │   ├── data/                  # `LiveRepository`, live rooms, comments, gift streaming
    │   └── presentation/          # Live discovery, host room, viewer room, coin race board
    ├── calls/                     # 1:1 Voice & Video Calling (ZEGOCLOUD)
    │   ├── data/                  # Call sessions, CallKit integration
    │   └── presentation/          # Incoming/outgoing call screens, `ZegoCallView`
    ├── chat/                      # Direct Messaging
    │   ├── data/                  # `ChatRepository`, Appwrite realtime subscriptions
    │   └── presentation/          # Thread list, active chat screen, message bubbles
    ├── social/                    # Posts & Stories
    │   ├── data/                  # `SocialRepository`, media upload & compression
    │   └── presentation/          # Feed screen, story viewer, create post, profile view
    ├── wallet/                    # Coin Purchases & Balance
    │   ├── data/                  # `WalletRepository`, Razorpay payment gateway
    │   └── presentation/          # Coin store, purchase confirmation, transaction history
    ├── earnings/                  # Creator Earnings & Cashouts
    │   ├── data/                  # `EarningsRepository`, payout requests
    │   └── presentation/          # Earnings dashboard, payout request modal
    ├── leaderboard/               # Top Gifters & Creators Ranking
    ├── nearby/                    # Geolocation-based user discovery
    ├── notifications/             # Notification center & badge counter
    ├── onboarding/                # App introduction slides
    ├── profile/                   # User profile, edit profile, settings, referral card
    ├── commerce/                  # User badges, reseller market, coin transfer sheets
    ├── support/                   # User reporting and support tickets
    └── legal/                     # Terms of Service & Privacy Policy screens
```

---

## 3. UI/UX Redesign Guidelines

Your objective is to completely revamp the visual design while preserving business logic:

1. **Keep `data/` directories untouched:**
   - Repositories (`*Repository`), models, API clients, and services contain the core backend logic, Appwrite subscriptions, and error handling. You do NOT need to rewrite these.
2. **Focus your redesign inside `presentation/` directories:**
   - Every feature has a `presentation/` folder containing the screens and widgets.
   - You can replace existing Flutter widgets with modern, redesigned layouts, custom themes, animations, and micro-interactions.
3. **Preserve State Hooks & Providers:**
   - The app uses **Riverpod** for reactive state and **GetIt** (`sl<Repository>()`) for service injection.
   - Keep the existing controller/notifier calls intact (e.g. `ref.read(...)`, `ref.watch(...)`).
4. **Theme Customization:**
   - Modify `lib/core/theme/app_theme.dart` to customize color palettes, gradients, fonts, and component themes globally.
   - Fonts used: `Outfit` and `DM Sans` (located in `assets/fonts/`).
5. **Assets:**
   - Asset directories (`assets/branding/`, `assets/images/`, `assets/fonts/`, `assets/sounds/`) are fully registered in `pubspec.yaml`. Add or replace assets keeping matching file paths or updating references in code.
