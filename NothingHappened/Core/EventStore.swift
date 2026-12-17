import Foundation
import Combine
import UIKit

enum EventStatus: String, Codable { case happening, unchanged, changed }
enum CaptureMode: String, Codable { case realtime, retrospective }
enum TimePrecision: String, Codable, CaseIterable { case exact, approximate, dateOnly, unknown }

struct EventChange: Identifiable, Codable {
    var id = UUID()
    var timestamp = Date()
    var content: String?
    var createdAt = Date()
}

struct LifeEvent: Identifiable, Codable {
    var id = UUID()
    var createdAt = Date()
    var startedAt: Date?
    var endedAt: Date?
    var timePrecision: TimePrecision = .exact
    var initialState: String?
    var description: String?
    var finalState: String?
    var status: EventStatus = .happening
    var captureMode: CaptureMode = .realtime
    var visualSeed = Int.random(in: 0..<100_000)
    var updatedAt = Date()
    var changes: [EventChange] = []

    var displayDate: Date { startedAt ?? createdAt }
    var duration: TimeInterval? {
        guard let startedAt, let endedAt else { return nil }
        return max(0, endedAt.timeIntervalSince(startedAt))
    }
}

@MainActor final class EventStore: ObservableObject {
    @Published private(set) var events: [LifeEvent] = []
    private let fileURL: URL

    init(fileURL: URL? = nil) {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        self.fileURL = fileURL ?? directory.appendingPathComponent("events.json")
        if let data = try? Data(contentsOf: self.fileURL),
           let decoded = try? JSONDecoder().decode([LifeEvent].self, from: data) {
            events = decoded
        }
    }

    var active: [LifeEvent] { events.filter { $0.status == .happening }.sorted { $0.createdAt < $1.createdAt } }

    func create(_ text: String) {
        var event = LifeEvent()
        event.startedAt = Date()
        event.description = text.nilIfBlank
        events.append(event)
        save()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func createRetrospective(initial: String, description: String, final: String,
                             status: EventStatus, date: Date?, precision: TimePrecision) {
        var event = LifeEvent()
        event.captureMode = .retrospective
        event.status = status
        event.timePrecision = precision
        event.startedAt = precision == .unknown ? nil : date
        event.endedAt = nil // A recalled date does not imply a known duration.
        event.initialState = initial.nilIfBlank
        event.description = description.nilIfBlank
        event.finalState = final.nilIfBlank
        events.append(event)
        save()
    }

    func addChange(to id: UUID, text: String) {
        update(id) { $0.changes.append(EventChange(content: text.nilIfBlank)) }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    func resolve(_ id: UUID, as status: EventStatus, final: String) {
        guard status != .happening else { return }
        update(id) {
            $0.status = status
            $0.endedAt = Date()
            $0.finalState = final.nilIfBlank
        }
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    func replace(_ event: LifeEvent) { update(event.id) { $0 = event } }
    func delete(_ id: UUID) { events.removeAll { $0.id == id }; save() }

    private func update(_ id: UUID, change: (inout LifeEvent) -> Void) {
        guard let index = events.firstIndex(where: { $0.id == id }) else { return }
        change(&events[index])
        events[index].updatedAt = Date()
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(events) else { return }
        do { try data.write(to: fileURL, options: .atomic) }
        catch { assertionFailure("Could not save events: \(error)") }
    }
}

extension String {
    var nilIfBlank: String? {
        let value = trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}
