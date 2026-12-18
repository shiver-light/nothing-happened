import Foundation

struct LifeEvent: Identifiable, Codable, Equatable {
    var id = UUID()
    var createdAt = Date()
    var startedAt: Date?
    var endedAt: Date?
    var timePrecision: TimePrecision = .exact
    var localDate: String?
    var initialState: String?
    var description: String?
    var finalState: String?
    var status: EventStatus = .happening
    var captureMode: CaptureMode = .realtime
    var visualSeed = Int.random(in: 1..<100_000)
    var updatedAt = Date()
    var changes: [EventChange] = []

    var displayDate: Date {
        if timePrecision == .dateOnly, let localDate {
            let parts = localDate.split(separator: "-").compactMap { Int($0) }
            if parts.count == 3, let day = Calendar.current.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])) { return day }
        }
        return startedAt ?? createdAt
    }
    var duration: TimeInterval? {
        guard timePrecision == .exact, let startedAt, let endedAt, endedAt >= startedAt else { return nil }
        return endedAt.timeIntervalSince(startedAt)
    }
}
