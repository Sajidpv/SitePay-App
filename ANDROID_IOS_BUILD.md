# SitePay – Android & iOS build guide

Application id / bundle id: **`com.sitepay.sitepay`** (Android `namespace` + `applicationId`; iOS `PRODUCT_BUNDLE_IDENTIFIER`).
Display name: SitePay. Min Android SDK: 23 (icon config) / Flutter default.

> **Status (honest):** these builds were NOT produced in the environment where this project was written
> (no Android SDK, no macOS/Xcode). The configs below were reviewed statically only.
> Web build, analyze and all 1,100+ tests were run. Treat the first real device build as the first test.

## 0. Prerequisites
```bash
flutter --version          # project was built with the SDK in /home/claude/sdk (Flutter 3.50 channel)
flutter pub get
flutter doctor -v
```

## 1. Android
```bash
# one-time, on YOUR machine (Android Studio installs the SDK; you accept the licences yourself)
flutter doctor --android-licenses

flutter build apk --debug                 # quick sideload test  -> build/app/outputs/flutter-apk/app-debug.apk
flutter build apk --release               # -> build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle --release         # -> build/app/outputs/bundle/release/app-release.aab (Play Store)
```
### Signing keystore
```bash
keytool -genkey -v -keystore ~/sitepay-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
Create `android/key.properties` (git-ignored, never share it):
```
storePassword=<your store password>
keyPassword=<your key password>
keyAlias=upload
storeFile=/home/you/sitepay-upload.jks
```
`android/app/build.gradle.kts` already reads this file; without it, release builds fall back to the debug key
(fine for testing, **not** accepted by Play).
### Play Console
1. Create app → package `com.sitepay.sitepay`. 2. Enrol in Play App Signing. 3. Upload the `.aab` to Internal testing.
4. Fill Data safety (the app only requests `INTERNET`; all data stays on the device), content rating, store listing.
5. Promote Internal → Closed → Production. Bump `version:` in `pubspec.yaml` (`1.0.0+N`) for every upload.

### Deep links (Android App Links)
`AndroidManifest.xml` has an `autoVerify` filter for host **`app.sitepay.example` (placeholder)** and a `sitepay://` scheme.
Change the host to your domain, then publish `https://<domain>/.well-known/assetlinks.json`:
```json
[{"relation":["delegate_permission/common.handle_all_urls"],
  "target":{"namespace":"android_app","package_name":"com.sitepay.sitepay",
            "sha256_cert_fingerprints":["<SHA-256 of your Play App Signing / upload cert>"]}}]
```
Fingerprint: `keytool -list -v -keystore ~/sitepay-upload.jks -alias upload` (or Play Console → App integrity).
`.htaccess`/`_headers` already allow `/.well-known/`; serve it as `application/json`.

## 2. iOS (needs macOS + Xcode)
```bash
cd ios && pod install && cd ..      # CocoaPods must be installed (brew install cocoapods)
open ios/Runner.xcworkspace
```
In Xcode → Runner target → **Signing & Capabilities**: choose your Team, keep bundle id `com.sitepay.sitepay`
(or change it consistently), enable *Automatically manage signing*.
```bash
flutter build ios --release         # device build
flutter build ipa --release         # -> build/ios/ipa/*.ipa  (add --export-options-plist=... for CI)
```
### TestFlight / App Store
Xcode → Product → Archive → Distribute App → App Store Connect (or `xcrun altool` / Transporter with the `.ipa`).
In App Store Connect: create the app with the same bundle id, add testers under TestFlight, answer the export
compliance question (no custom encryption), add privacy details (no data collected).
### Universal links (not configured yet)
Add capability *Associated Domains* → `applinks:<your-domain>`, and serve
`https://<domain>/.well-known/apple-app-site-association` (no extension, `application/json`):
```json
{"applinks":{"details":[{"appIDs":["<TEAMID>.com.sitepay.sitepay"],"components":[{"/":"/*"}]}]}}
```
The custom scheme `sitepay://` already works without this.

## 3. Icons & splash (already generated and committed; regenerate after changing assets)
```bash
dart run flutter_launcher_icons       # reads flutter_launcher_icons: in pubspec.yaml (assets/brand/*)
dart run flutter_native_splash:create # reads flutter_native_splash: (light #EEF6F2 / dark #0A1A16, Android 12 splash)
```

## 4. Static review done (no build)
* AndroidManifest: only `INTERNET`; launcher activity; https App Link (placeholder host) + `sitepay` scheme; `@mipmap/launcher_icon` present for all densities + adaptive v26.
* Info.plist: name/display name SitePay, `LaunchScreen` storyboard, no usage-description keys needed (no camera/location/photos).
* Splash drawables present incl. night variants; iOS `AppIcon`, `LaunchImage`, `LaunchBackground` assets present.
* Open questions to check on first device build: Gradle/AGP versions vs your installed JDK 17, Pod install (CocoaPods was unreachable here), share/printing plugins on iOS.
