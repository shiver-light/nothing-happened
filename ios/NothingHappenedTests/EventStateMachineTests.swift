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

    func testFixedOrganicRadius() {
        XCTAssertEqual(OrganicMath.radius(angle: 0, seed: 123, changes: 2, time: 0), 50.15916380783705, accuracy: 0.000001)
        XCTAssertEqual(OrganicMath.radius(angle: 0, seed: 0, changes: 0, time: 0), 49, accuracy: 0.000001)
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
