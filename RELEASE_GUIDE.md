# Production Release Guide — Used Craft Track

Complete checklist for building, signing, and releasing **Android (AAB / APK)**, **iOS (IPA)**, and the **Backend API**.

---

## 1. Prerequisites

- **Flutter SDK** `>=3.47.0` (Dart `>=3.14.3`) — *not currently installed in this build machine*
- **Android:** JDK 17/21 + Android SDK (`ANDROID_HOME` configured)
- **iOS:** macOS with Xcode 16+, CocoaPods, and an Apple Developer account
- **Backend:** Node.js `>=20` + Neon PostgreSQL (or Postgres 14+)

---

## 2. Android Signed Release (AAB & Split APKs)

Release optimization is already configured in [build.gradle.kts](Source-Code/android/app/build.gradle.kts):
- R8 code shrinking (`isMinifyEnabled = true`) & resource shrinking (`isShrinkResources = true`)
- ProGuard keep rules in [proguard-rules.pro](Source-Code/android/app/proguard-rules.pro)
- Hardened [AndroidManifest.xml](Source-Code/android/app/src/main/AndroidManifest.xml) (`allowBackup="false"`, `usesCleartextTraffic="false"`)
- `minSdk = 23`

### Step A — Create your upload keystore (one-time)
```powershell
.\Source-Code\scripts\build_release.ps1 -GenerateKeystore
```
Copy `Source-Code/android/key.properties.example` to `Source-Code/android/key.properties` and enter your passwords. Both `key.properties` and `*.jks` are gitignored — **never commit them**.

### Step B — Build signed APK & AAB with Dart obfuscation
```powershell
.\Source-Code\scripts\build_release.ps1
```
Outputs:
- `Source-Code/build/app/outputs/bundle/release/app-release.aab` (upload to **Google Play Console**)
- `Source-Code/build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`
- `Source-Code/build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk`

Keep `build/debug-info/` safely archived to symbolicate crash stack traces.

---

## 3. iOS Release Build (macOS + Xcode)

Run on macOS:
```bash
cd Source-Code
flutter pub get
flutter build ios --release --obfuscate --split-debug-info=build/debug-info/ios
# Or produce signed IPA:
flutter build ipa --release --obfuscate --split-debug-info=build/debug-info/ios
```
Configure **Bundle Identifier**, **Signing Team**, **App Store Connect** capabilities, and `NSCameraUsageDescription` / `NSPhotoLibraryUsageDescription` (when native camera/gallery capture is added) in Xcode.

---

## 4. Production Backend & Security Checklist

1. Provision a **Neon PostgreSQL** database and run `psql "$DATABASE_URL" -f backend/schema.sql`.
2. Deploy `backend/` with HTTPS and set environment variables from `backend/.env.example`:
   - `DATABASE_URL`
   - `TOKEN_SECRET` (random 32+ bytes)
   - `RAZORPAY_KEY_ID` & `RAZORPAY_KEY_SECRET` (server-side only!)
   - `ALLOWED_ORIGIN` (your exact web/API origin)
3. Replace local/test adapters with live production providers:
   - **Auth:** Firebase Auth / Supabase Auth / Neon Auth + SMS OTP webhook
   - **Payments:** `razorpay_flutter` (public `key_id` only) + backend HMAC verification
   - **Storage:** S3 / Neon Object Storage / Firebase Storage (encrypted at rest)
   - **OCR:** `google_mlkit_text_recognition` or Cloud Vision API
   - **Notifications:** FCM (Push), Twilio / MSG91 (SMS), Resend / SMTP (Email)
   - **Secrets:** `flutter_secure_storage` backed by Android Keystore / iOS Keychain
   - **Web HTTP client:** Replace `dart:io` `HttpClient` in `BackendApiClient` with `package:http` if calling the REST API from Flutter Web.
