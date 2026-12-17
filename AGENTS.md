# Repository Guidelines

## Project Structure & Module Organization

`NothingHappened.xcodeproj` is the iOS app project. Source lives in `NothingHappened/`: `App/` holds the entry point and design colors, `Core/` owns the event model and local JSON store, `VisualEngine/` draws the organic circle, and `Features/` contains the screens. Keep persistence and event rules out of view code. There are currently no external assets or third-party packages.

## Build, Test, and Development Commands

Open `NothingHappened.xcodeproj` in Xcode and run the `NothingHappened` scheme on an iOS 17 or later simulator. From a shell with Xcode selected:

```sh
xcodebuild -project NothingHappened.xcodeproj -scheme NothingHappened -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

The project has no test target yet. When adding one, run it with `xcodebuild test` using an installed simulator destination. The app stores data on device in Application Support as `events.json`; deleting the app clears local records.

## Coding Style & Naming Conventions

Use four spaces for Swift indentation and descriptive `UpperCamelCase` type names with `lowerCamelCase` properties and methods. Follow SwiftUI conventions: small views, explicit state ownership, and semantic accessibility labels for visual controls. Keep the warm gray palette in `Palette`; draw event shapes with paths instead of image files. Format with Xcode's standard Swift formatting and avoid introducing a formatter dependency without a project-wide decision.

## Testing Guidelines

When adding tests, use XCTest and name files `*Tests.swift`. Prioritize event lifecycle cases: multiple active events, unknown retrospective time, restart persistence, resolution cancellation, and editing or deleting an active event. Verify the quiet home state visually on a simulator after changes to navigation or animation.

## Commit & Pull Request Guidelines

This directory had no Git history when the project was created, so no existing commit convention can be inferred. Use short imperative commit subjects, such as `Add retrospective event flow`. Pull requests should explain user-visible behavior, note local data or migration effects, include a simulator screenshot for UI changes, and list the build or test command run.

## Product Constraints

Keep text optional and events independent. Never infer an event outcome or invent a duration for recalled events. Preserve active events across launches and never end them because a view closes or the date changes. Avoid accounts, social sharing, scores, streaks, and reminders.
