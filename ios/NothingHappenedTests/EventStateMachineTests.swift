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
