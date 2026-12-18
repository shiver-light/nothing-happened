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
        do { events = try repository.load() }
        catch { loadFailed = true; errorMessage = "记录暂时无法读取。请保留应用数据并重试。" }
    }

    func retryLoad() {
        do { events = try repository.load(); loadFailed = false; errorMessage = nil }
        catch { errorMessage = "记录暂时无法读取。请保留应用数据并重试。" }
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
