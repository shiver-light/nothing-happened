import Foundation

enum RepositoryError: Error { case unsupportedVersion, corruptData, writeFailed }

struct EventEnvelope: Codable {
    let schemaVersion: Int
    let events: [LifeEvent]
}

final class JSONEventRepository {
    let fileURL: URL
    init(fileURL: URL? = nil) {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        self.fileURL = fileURL ?? directory.appendingPathComponent("events.json")
    }

    func load() throws -> [LifeEvent] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        let data = try Data(contentsOf: fileURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let envelope = try? decoder.decode(EventEnvelope.self, from: data) {
            guard envelope.schemaVersion == 1 else { throw RepositoryError.unsupportedVersion }
            return envelope.events
        }
        // Previous releases wrote a top-level array with Swift's reference-date seconds.
        let legacyDecoder = JSONDecoder()
        guard let legacy = try? legacyDecoder.decode([LifeEvent].self, from: data) else { throw RepositoryError.corruptData }
        let backup = fileURL.appendingPathExtension("legacy-backup")
        if !FileManager.default.fileExists(atPath: backup.path) { try data.write(to: backup, options: .atomic) }
        try save(legacy)
        let reread = try decoder.decode(EventEnvelope.self, from: Data(contentsOf: fileURL))
        guard reread.events.map(\.id) == legacy.map(\.id) else { throw RepositoryError.corruptData }
        return reread.events
    }

    func save(_ events: [LifeEvent]) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(EventEnvelope(schemaVersion: 1, events: events))
        do { try data.write(to: fileURL, options: .atomic) }
        catch { throw RepositoryError.writeFailed }
    }
}
