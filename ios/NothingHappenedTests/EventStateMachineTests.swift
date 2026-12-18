import XCTest
@testable import NothingHappened

final class EventStateMachineTests: XCTestCase {
    func testMultipleEventsAndIndependentResolution() throws {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let first = EventStateMachine.createRealtime(text: "", now: start, seed: 12)
        let second = EventStateMachine.createRealtime(text: "another", now: start, seed: 13)
        XCTAssertNil(first.description)
        let changed = try EventStateMachine.addChange(to: first, text: "", now: start.addingTimeInterval(60))
        XCTAssertNil(changed.changes[0].content)
        let ended = try EventStateMachine.resolve(changed, as: .unchanged, final: "", now: start.addingTimeInterval(120))
        XCTAssertEqual(ended.status, .unchanged)
        XCTAssertEqual(second.status, .happening)
        XCTAssertThrowsError(try EventStateMachine.resolve(ended, as: .changed, final: ""))
        XCTAssertThrowsError(try EventStateMachine.addChange(to: ended, text: "later"))
    }

    func testRetrospectiveUnknownAndDateOnly() throws {
        let unknown = try EventStateMachine.createRetrospective(initial: "", description: "", final: "", status: .changed, date: nil, precision: .unknown)
        XCTAssertNil(unknown.startedAt)
        XCTAssertNil(unknown.duration)
        XCTAssertNil(unknown.endedAt)
        let dated = try EventStateMachine.createRetrospective(initial: "", description: "", final: "", status: .unchanged, date: Date(), precision: .dateOnly)
        XCTAssertNotNil(dated.localDate)
        XCTAssertNil(dated.duration)
    }

    func testOrganicMathAndTransientEffects() {
        XCTAssertEqual(OrganicMath.radius(angle: 0, seed: 123, time: 0), 50.03533125344069, accuracy: 0.000001)
        XCTAssertEqual(OrganicMath.radius(angle: 0, seed: 0, time: 0, active: false), 49, accuracy: 0.000001)
        XCTAssertEqual(OrganicMath.radius(angle: 1, seed: 123, time: 0, active: false), 49, accuracy: 0.000001)
        XCTAssertEqual(OrganicMath.radius(angle: 0, seed: 0, time: .pi / 1.4, active: false), 49.65, accuracy: 0.000001)
        XCTAssertEqual(OrganicMath.radius(angle: 0, seed: 0, time: 0, active: true, reduceMotion: true), 49, accuracy: 0.000001)
        XCTAssertEqual(OrganicMath.entryTurbulence(elapsed: 0), 0)
        XCTAssertEqual(OrganicMath.entryTurbulence(elapsed: 1.2), 1)
        XCTAssertEqual(OrganicMath.settlementDisplacement(progress: 1, changed: true), 0, accuracy: 0.000001)
        XCTAssertEqual(OrganicMath.settlementDisplacement(progress: 1, changed: false), 0)
        XCTAssertEqual(OrganicMath.outlineRadii.count, 3)
        let angle = 123.0 * 0.01 + 2 * 2.39996
        let base = OrganicMath.radius(angle: angle, seed: 123, time: 0)
        XCTAssertEqual(OrganicMath.radius(angle: angle, seed: 123, time: 0, rippleElapsed: 0, rippleCount: 2), base, accuracy: 0.000001)
        XCTAssertEqual(OrganicMath.radius(angle: angle, seed: 123, time: 0, rippleElapsed: 0.8, rippleCount: 2), base + 3.5, accuracy: 0.000001)
        XCTAssertEqual(OrganicMath.radius(angle: angle, seed: 123, time: 0, rippleElapsed: 1.6, rippleCount: 2), base, accuracy: 0.000001)
    }

    func testStableActiveSelection() {
        let a = EventStateMachine.createRealtime(text: "等一个人的消息。", seed: 1)
        let b = EventStateMachine.createRealtime(text: "雨还没有停。", seed: 2)
        let c = EventStateMachine.createRealtime(text: "去楼下走走。", seed: 3)
        let all = [a, b, c]
        XCTAssertEqual(ActiveSelection.resolved(nil, in: all), c.id)
        XCTAssertEqual(ActiveSelection.adjacent(c.id, in: all, step: -1), b.id)
        XCTAssertEqual(ActiveSelection.adjacent(b.id, in: all, step: -1), a.id)
        XCTAssertEqual(ActiveSelection.adjacent(a.id, in: all, step: -1), a.id)
        XCTAssertEqual(ActiveSelection.adjacent(a.id, in: all, step: 1), b.id)
        XCTAssertEqual(ActiveSelection.adjacent(b.id, in: all, step: 1), c.id)
        XCTAssertEqual(ActiveSelection.adjacent(c.id, in: all, step: 1), c.id)
        XCTAssertEqual(ActiveSelection.afterRemoval(b.id, removed: a.id, from: all), b.id)
        XCTAssertEqual(ActiveSelection.afterRemoval(b.id, removed: b.id, from: all), c.id)
        XCTAssertEqual(ActiveSelection.afterRemoval(c.id, removed: c.id, from: all), b.id)
        XCTAssertNil(ActiveSelection.afterRemoval(a.id, removed: a.id, from: [a]))
    }

    func testUnknownTimeCannotCarryDates() {
        var event = EventStateMachine.createRealtime(text: "", seed: 1)
        event.timePrecision = .unknown
        XCTAssertThrowsError(try EventStateMachine.validate(event))
        event.startedAt = nil
        event.endedAt = Date()
        XCTAssertThrowsError(try EventStateMachine.validate(event))
        event.endedAt = nil
        XCTAssertNoThrow(try EventStateMachine.validate(event))
        event.timePrecision = .exact
        XCTAssertThrowsError(try EventStateMachine.validate(event))
    }

    func testCrossDayProjectionAndEmptyText() throws {
        var calendar = Calendar(identifier: .gregorian); calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let format = ISO8601DateFormatter()
        let start = format.date(from: "2026-12-16T23:18:00Z")!
        let changeDay = format.date(from: "2026-12-18T14:32:00Z")!
        let end = format.date(from: "2026-12-19T09:15:00Z")!
        var event = EventStateMachine.createRealtime(text: "private", now: start, seed: 9)
        event = try EventStateMachine.addChange(to: event, text: "", now: changeDay)
        event = try EventStateMachine.resolve(event, as: .unchanged, final: "", now: end)
        let days = (16...19).map { calendar.date(from: DateComponents(year: 2026, month: 12, day: $0))! }
        XCTAssertEqual(days.map { EventDayProjection.mark(event, on: $0, now: end, calendar: calendar) }, [.activity, .continuation, .activity, .activity])
        XCTAssertEqual(EventDayProjection.gapDays(start, changeDay, calendar: calendar), 1)
        XCTAssertEqual(EventDayProjection.gapText(7), "其间，七天无事发生。")
        let blank = EventChange(id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!, timestamp: start)
        XCTAssertEqual(EmptyChangeText.display(blank), "微澜")
        XCTAssertEqual(blank.content, nil)
    }

    @MainActor func testBackupImportPreviewAndConflict() throws {
        let base = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: base) }
        let source = EventStore(fileURL: base.appendingPathComponent("source.json"))
        let id = try XCTUnwrap(source.create("private"))
        let backup = try source.backup()
        let target = EventStore(fileURL: base.appendingPathComponent("target.json"))
        let backupData = try Data(contentsOf: backup)
        let fractional = try XCTUnwrap(String(data: backupData, encoding: .utf8)).replacingOccurrences(of: "Z\"", with: ".123Z\"")
        XCTAssertEqual(try target.previewImport(Data(fractional.utf8)).additions.count, 1)
        let preview = try target.previewImport(backupData)
        XCTAssertEqual(preview.additions.map(\.id), [id])
        XCTAssertTrue(target.importEvents(preview))
        let repeated = try target.previewImport(Data(contentsOf: backup))
        XCTAssertEqual(repeated.duplicates, 1)
        XCTAssertEqual(repeated.additions.count, 0)
        var changed = try XCTUnwrap(source.events.first)
        changed.description = "different"
        let encoder = JSONEncoder(); encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(EventEnvelope(schemaVersion: 1, events: [changed]))
        let conflicts = try target.previewImport(data)
        XCTAssertEqual(conflicts.conflicts, 1)
        XCTAssertTrue(conflicts.additions.isEmpty)
        XCTAssertEqual(target.events.first?.description, "private")
    }

    @MainActor func testEraseIsolatedRepository() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appendingPathComponent("events.json")
        let store = EventStore(fileURL: file)
        XCTAssertNotNil(store.create("isolated test record"))
        XCTAssertTrue(store.eraseEverything())
        XCTAssertTrue(try JSONEventRepository(fileURL: file).load().isEmpty)
    }

    func testLegacyMigrationAndCorruptionProtection() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let file = dir.appendingPathComponent("events.json")
        let event = EventStateMachine.createRealtime(text: "private", seed: 99)
        try JSONEncoder().encode([event]).write(to: file)
        let repo = JSONEventRepository(fileURL: file)
        XCTAssertEqual(try repo.load().first?.visualSeed, 99)
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.appendingPathExtension("legacy-backup").path))
        XCTAssertEqual(try repo.load().first?.description, "private")
        try Data("broken".utf8).write(to: file)
        XCTAssertThrowsError(try repo.load())
        XCTAssertEqual(String(data: try Data(contentsOf: file), encoding: .utf8), "broken")
    }
}
