param(
  [switch]$GenerateKeystore,
  [string]$KeystorePath = "Source-Code/android/upload-keystore.jks"
)

$ErrorActionPreference = "Stop"

if ($GenerateKeystore) {
  if (-not (Get-Command keytool -ErrorAction SilentlyContinue)) {
    Write-Error "keytool not found. Install JDK 17/21 first."
  }
  Write-Host "Generating upload keystore at $KeystorePath ..."
  keytool -genkey -v -keystore $KeystorePath -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
  Write-Host "Now copy Source-Code/android/key.properties.example to Source-Code/android/key.properties and fill in your passwords."
  exit 0
}

if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
  Write-Error "Flutter SDK not found in PATH. Install Flutter >=3.47.0 first, then re-run this script."
}

Push-Location "Source-Code"
try {
  Write-Host "1/5 Fetching dependencies..."
  flutter pub get

  Write-Host "2/5 Running static analysis..."
  flutter analyze

  Write-Host "3/5 Running unit, widget, and E2E tests..."
  flutter test

  if (-not (Test-Path "android/key.properties")) {
    Write-Warning "android/key.properties not found — release builds will fall back to DEBUG signing. Do NOT upload debug-signed builds to Google Play!"
  }

  Write-Host "4/5 Building split release APKs..."
  flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/debug-info/apk

  Write-Host "5/5 Building release App Bundle (AAB)..."
  flutter build appbundle --release --obfuscate --split-debug-info=build/debug-info/aab

  Write-Host "`nRelease Artifacts & SHA-256 Checksums:"
  $artifacts = @(
    "build/app/outputs/flutter-apk/app-arm64-v8a-release.apk",
    "build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk",
    "build/app/outputs/bundle/release/app-release.aab"
  )
  foreach ($file in $artifacts) {
    if (Test-Path $file) {
      $hash = (Get-FileHash $file -Algorithm SHA256).Hash
      $sizeMb = [math]::Round((Get-Item $file).Length / 1MB, 2)
      Write-Host "  $file ($sizeMb MB)  SHA256: $hash"
    }
  }
} finally {
  Pop-Location
}
