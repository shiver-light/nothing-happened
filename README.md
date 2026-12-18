# 无事发生 · Nothing Happened

An offline, private place for events that may leave no visible result. Two independent native apps follow the same [product rules](docs/PRD.md) and [data contract](docs/DATA_MODEL.md).

## iOS

Open `ios/NothingHappened.xcodeproj` in Xcode. It targets iOS 17 and retains the original Bundle ID and Application Support `events.json` location. Build with:

```sh
xcodebuild -project ios/NothingHappened.xcodeproj -scheme NothingHappened -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

## Android

Open `android/` in Android Studio. It targets Android 26+ and stores records in app-private `events.json`. From `android/`:

```sh
./gradlew assembleDebug
./gradlew testDebugUnitTest
./gradlew lintDebug
```

The Debug APK is normally at `android/app/build/outputs/apk/debug/app-debug.apk`. A Release APK built without a signing configuration is unsigned. No account or network connection is required. See each platform's `AGENTS.md` and [platform parity](docs/PLATFORM_PARITY.md) for implementation and verification status.
