import Foundation
import Combine

@MainActor final class EventStore: ObservableObject {
    @Published private(set) var events: [LifeEvent] = []
    @Published var errorMessage: String?
    private let repository: JSONEventRepository
    private var loadFailed = false
    var canRetryLoad: Bool { loadFailed }

    init(fileURL: URL? = nil) {
        repository = JSONEventRepository(fileURL: fileURL)
        let shares = FileManager.default.temporaryDirectory.appendingPathComponent("NothingHappenedShares", isDirectory: true)
        if let files = try? FileManager.default.contentsOfDirectory(at: shares, includingPropertiesForKeys: [.contentModificationDateKey]) {
            for file in files where ((try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .now) < Date().addingTimeInterval(-7 * 86400) {
                try? FileManager.default.removeItem(at: file)
            }
        }
        do { events = try repository.load() }
        catch { loadFailed = true; errorMessage = "记录暂时无法读取。请保留应用数据并重试。" }
    }

    func retryLoad() {
        do { events = try repository.load(); loadFailed = false; errorMessage = nil }
        catch { errorMessage = "记录暂时无法读取。请保留应用数据并重试。" }
    }

    struct ImportPreview {
        let incoming: [LifeEvent]
        let additions: [LifeEvent]
        let duplicates: Int
        let conflicts: Int
    }
    func backup(_ selected: [LifeEvent]? = nil) throws -> URL {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("NothingHappenedShares", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder(); encoder.dateEncodingStrategy = .iso8601; encoder.outputFormatting = [.sortedKeys]
        let content = try encoder.encode(EventEnvelope(schemaVersion: 1, events: selected ?? events))
        let file = directory.appendingPathComponent("无事发生_\(UUID().uuidString).json")
        try content.write(to: file, options: .atomic)
        return file
    }
    func dayText(_ day: Date) throws -> URL {
        let calendar = Calendar.current
        let formatter = DateFormatter(); formatter.dateFormat = "yyyy.MM.dd"
        var lines = ["无事发生", "Nothing Happened.", "", formatter.string(from: day)]
        for event in EventDayProjection.events(events, on: day) {
            lines.append("")
            let starts = event.startedAt.map { calendar.isDate($0, inSameDayAs: day) } ?? false
            let ends = event.endedAt.map { calendar.isDate($0, inSameDayAs: day) } ?? false
            if starts {
                lines.append("有事发生")
                if let text = event.initialState ?? event.description { lines.append(text) }
            } else if !ends && !event.changes.contains(where: { calendar.isDate($0.timestamp, inSameDayAs: day) }) {
                lines.append("仍在发生。")
                lines.append("始于 " + event.displayDate.formatted(.dateTime.month().day()))
            }
            for change in event.changes.filter({ calendar.isDate($0.timestamp, inSameDayAs: day) }).sorted(by: { $0.timestamp < $1.timestamp }) {
                lines.append(change.timestamp.formatted(.dateTime.hour().minute()))
                lines.append(EmptyChangeText.display(change))
            }
            if ends { lines.append(event.finalState ?? (event.status == .changed ? "有些不同了。" : "一切都和之前一样。")) }
        }
        lines.append(""); lines.append("无事发生过很多次。")
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("NothingHappenedShares", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("无事发生_\(formatter.string(from: day))_\(UUID().uuidString).txt")
        try lines.joined(separator: "\n\n").write(to: url, atomically: true, encoding: .utf8)
        return url
    }
    func previewImport(_ data: Data) throws -> ImportPreview {
        guard data.count <= 20_000_000 else { throw RepositoryError.corruptData }
        let decoder = JSONEventRepository.versionedDecoder()
        let envelope = try decoder.decode(EventEnvelope.self, from: data)
        guard envelope.schemaVersion == 1 else { throw RepositoryError.unsupportedVersion }
        var seen = Set<UUID>()
        for event in envelope.events {
            guard seen.insert(event.id).inserted else { throw RepositoryError.corruptData }
            guard Set(event.changes.map(\.id)).count == event.changes.count else { throw RepositoryError.corruptData }
            try EventStateMachine.validate(event)
        }
        let local = Dictionary(uniqueKeysWithValues: events.map { ($0.id, $0) })
        return ImportPreview(incoming: envelope.events,
            additions: envelope.events.filter { local[$0.id] == nil },
            duplicates: envelope.events.filter { local[$0.id] == $0 }.count,
            conflicts: envelope.events.filter { local[$0.id] != nil && local[$0.id] != $0 }.count)
    }
    func importEvents(_ preview: ImportPreview) -> Bool {
        guard !preview.additions.isEmpty else { return true }
        return commit(events + preview.additions)
    }
    func eraseEverything() -> Bool {
        guard commit([]) else { return false }
        do {
            let backup = repository.fileURL.appendingPathExtension("legacy-backup")
            if FileManager.default.fileExists(atPath: backup.path) { try FileManager.default.removeItem(at: backup) }
            let shares = FileManager.default.temporaryDirectory.appendingPathComponent("NothingHappenedShares", isDirectory: true)
            if FileManager.default.fileExists(atPath: shares.path) { try FileManager.default.removeItem(at: shares) }
            guard try repository.load().isEmpty else { throw RepositoryError.corruptData }
            return true
        } catch { errorMessage = "记录已清除，但内部副本尚未清理。请重试。"; return false }
    }
    var active: [LifeEvent] { events.filter { $0.status == .happening }.sorted { $0.createdAt < $1.createdAt } }
    @discardableResult func create(_ text: String) -> UUID? {
        let event = EventStateMachine.createRealtime(text: text)
        return commit(events + [event]) ? event.id : nil
    }
    @discardableResult func createRetrospective(initial: String, description: String, final: String,
                                               status: EventStatus, date: Date?, precision: TimePrecision) -> Bool {
        do { return commit(events + [try EventStateMachine.createRetrospective(initial: initial, description: description, final: final, status: status, date: date, precision: precision)]) }
        catch { return invalid() }
    }
    @discardableResult func addChange(to id: UUID, text: String) -> Bool {
        update(id) { try EventStateMachine.addChange(to: $0, text: text) }
    }
    @discardableResult func resolve(_ id: UUID, as status: EventStatus, final: String) -> Bool {
        update(id) { try EventStateMachine.resolve($0, as: status, final: final) }
    }
    @discardableResult func replace(_ event: LifeEvent) -> Bool {
        update(event.id) { try EventStateMachine.edit(original: $0, candidate: event) }
    }
    @discardableResult func delete(_ id: UUID) -> Bool {
        guard events.contains(where: { $0.id == id }) else { return invalid() }
        return commit(events.filter { $0.id != id })
    }
    private func update(_ id: UUID, transform: (LifeEvent) throws -> LifeEvent) -> Bool {
        guard let index = events.firstIndex(where: { $0.id == id }) else { return invalid() }
        do { var candidate = events; candidate[index] = try transform(candidate[index]); return commit(candidate) }
        catch { return invalid() }
    }
    private func invalid() -> Bool { errorMessage = "这次修改暂时无法完成。请检查事件时间或状态。"; return false }
    private func commit(_ candidate: [LifeEvent]) -> Bool {
        guard !loadFailed else { errorMessage = "记录尚未读取，无法覆盖现有数据。"; return false }
        do { try repository.save(candidate); events = candidate; errorMessage = nil; return true }
        catch { errorMessage = "记录暂时无法保存。请重试。"; return false }
    }
}
