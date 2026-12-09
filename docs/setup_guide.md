# Hafez (حافظ) — Setup & Build Guide

## Environment
- **Flutter**: 3.47.0 (stable channel)
- **Dart**: 3.13.0
- **Android**: AGP 9.1.0, Java 17, core library desugaring enabled (`desugar_jdk_libs:2.1.4`), `FlutterFragmentActivity` for `local_auth`
- **iOS**: `Info.plist` configured with Arabic/English localizations, camera, photo library, and Face ID usage descriptions; `AppDelegate.swift` sets `UNUserNotificationCenter` delegate.

## Running Locally
```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Building Release APK
```bash
flutter build apk --release
```
