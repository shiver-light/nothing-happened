# Android Contributor Guide

## Native structure

Keep one `app` module. `core/model` defines the JSON contract, `core/domain` owns pure event rules, `core/persistence` owns atomic private-file writes, `core/EventViewModel` publishes `StateFlow`, `designsystem` owns color and typography, `visualengine` draws the circle, and `features` owns Compose screens. Use four spaces and official Kotlin style.

## Product and lifecycle

Follow the root and iOS product rules and the documents in `docs/`. Never finish an event on Back, Activity recreation, a date change, or process restart. Persist first, then publish state and animate. Keep personal text out of logs. The manifest has no network or storage permission and disables cloud backup.

## Validation

From `android/`, run `./gradlew assembleDebug testDebugUnitTest lintDebug assembleRelease`. Check TalkBack, font scaling, keyboard, insets, and reduced motion on a device. Compare state transitions, JSON values, colors, and circle math with `shared/`. Keep `local.properties`, APKs, keystores, and user data out of Git.
