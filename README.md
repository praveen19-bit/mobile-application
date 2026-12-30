# RainWater Calculator

A Flutter mobile and web application for planning and estimating rainwater harvesting potential.

![App Shell](assets/screenshots/01-app-shell.png)

## Features

- **Home (Dashboard)** — Collection planner overview with quick access to start a calculation.
- **Calculate** — Rainwater harvesting calculator screen.
- **History** — View saved rainwater calculations.
- **Guide** — Rainwater harvesting tips and guidance.
- **Material 3 UI** — Light and dark theme support (`ThemeMode.system`) with bottom navigation.

## Project Structure

```text
.
├── Source-Code/          # Flutter application source code
│   ├── lib/
│   │   ├── app.dart      # Root app shell & bottom navigation
│   │   ├── main.dart     # Application entry point
│   │   ├── screens/      # Dashboard, Calculator, History, and Guide screens
│   │   ├── theme/        # Light & dark Material theme configuration
│   │   └── ...
│   ├── android/          # Android platform configuration
│   ├── web/              # Web platform configuration
│   ├── test/             # Widget tests
│   └── pubspec.yaml      # Flutter dependencies & metadata
├── assets/               # App screenshots and media assets
├── apk/                  # Release APK builds
└── setup/                # Project template setup and tooling
```

## Getting Started

All Flutter commands should be run from inside the `Source-Code/` directory.

### Prerequisites

- Flutter SDK (Dart `^3.14.3`)
- Android Studio / Android SDK (for Android builds) or Chrome (for Web)

### Run Locally

```powershell
cd Source-Code
flutter pub get
flutter run -d chrome --web-port=8080   # Run on Web
flutter run                             # Run on Android device/emulator
```

### Run Tests & Static Analysis

```powershell
cd Source-Code
flutter analyze
flutter test
```

### Build Release APK

```powershell
cd Source-Code
flutter build apk --release
```
