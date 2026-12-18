# Repository Guidelines

## Product rules

Nothing Happened is a quiet, private, offline record of a disturbance and its outcome. Text, an end time, and a final explanation are optional. Multiple events may remain active. The user alone chooses `unchanged` or `changed`; cancellation and “not yet” leave an event `happening`. Do not add streaks, scores, dashboards, accounts, social features, analytics, or reminders. Read [docs/PRD.md](docs/PRD.md) and [docs/EVENT_STATE_MACHINE.md](docs/EVENT_STATE_MACHINE.md) before changing behavior.

## Repository layout

`ios/` contains the SwiftUI app, its original Xcode project, and iOS rules. `android/` contains one native Compose app module and Android rules. `shared/` holds the versioned JSON schema, design values, and fixtures. `docs/` is the cross-platform product contract. Do not introduce a shared runtime or duplicate platform UI code.

## Development commands

Run `xcodebuild -project ios/NothingHappened.xcodeproj -scheme NothingHappened -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build` from the repository root. Run `./gradlew assembleDebug`, `./gradlew testDebugUnitTest`, and `./gradlew lintDebug` from `android/`. Both apps must work offline. Never commit signing keys, `local.properties`, or user records.

## Coding and testing

Use four-space indentation. Swift types use `UpperCamelCase` and members use `lowerCamelCase`; Kotlin follows the same names and official style. Keep models and state rules independent of UI. Check a change to one platform against [docs/PLATFORM_PARITY.md](docs/PLATFORM_PARITY.md) and the shared fixtures. A data change requires migration review for both platforms; do not fix decoding errors by deleting records. Test invalid transitions, unknown time, concurrent events, persistence failures, and restart recovery. State clearly whether a feature was implemented, built, tested, or only reviewed.

## Commits and reviews

Use small imperative commits such as `refactor: move iOS project into ios`. Include the affected user flow, data compatibility, and actual build results in review descriptions. Do not push, merge, or publish without explicit authorization. The user may limit a task to one platform; follow that scope.

## 隐私与文件迁移

应用锁偏好不得写入事件 JSON。按日 TXT 只能包含选定日期的私人内容；JSON 备份保留原始事件标识与变化。导入先校验、预览，再原子合并。永久删除须清理内部记录和内部分享副本，任何删除测试都必须使用隔离数据。
