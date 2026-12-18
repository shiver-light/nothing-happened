import Foundation

enum EventRuleError: Error { case notFound, invalidTransition, invalidTime, invalidStatus }

enum EventStateMachine {
    static func createRealtime(text: String, now: Date = Date(), seed: Int = Int.random(in: 1..<100_000)) -> LifeEvent {
        var event = LifeEvent()
        event.createdAt = now; event.updatedAt = now; event.startedAt = now
        event.visualSeed = seed; event.description = text.nilIfBlank
        return event
    }

    static func createRetrospective(initial: String, description: String, final: String,
                                    status: EventStatus, date: Date?, precision: TimePrecision,
                                    now: Date = Date(), seed: Int = Int.random(in: 1..<100_000)) throws -> LifeEvent {
        guard status != .happening else { throw EventRuleError.invalidStatus }
        var event = LifeEvent()
        event.createdAt = now; event.updatedAt = now; event.captureMode = .retrospective
        event.status = status; event.timePrecision = precision
        event.startedAt = precision == .unknown ? nil : date
        if precision == .dateOnly, let date {
            let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
            event.localDate = String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
        }
        event.endedAt = nil; event.initialState = initial.nilIfBlank
        event.description = description.nilIfBlank; event.finalState = final.nilIfBlank
        event.visualSeed = seed
        try validate(event)
        return event
    }

    static func addChange(to event: LifeEvent, text: String, now: Date = Date()) throws -> LifeEvent {
        guard event.status == .happening else { throw EventRuleError.invalidTransition }
        var next = event
        next.changes.append(EventChange(timestamp: now, content: text.nilIfBlank, createdAt: now))
        next.updatedAt = now
        return next
    }

    static func resolve(_ event: LifeEvent, as status: EventStatus, final: String, now: Date = Date()) throws -> LifeEvent {
        guard event.status == .happening, status != .happening else { throw EventRuleError.invalidTransition }
        guard event.startedAt.map({ now >= $0 }) ?? true else { throw EventRuleError.invalidTime }
        var next = event
        next.status = status; next.endedAt = now; next.finalState = final.nilIfBlank; next.updatedAt = now
        try validate(next)
        return next
    }

    static func edit(original: LifeEvent, candidate: LifeEvent, now: Date = Date()) throws -> LifeEvent {
        guard original.id == candidate.id, original.visualSeed == candidate.visualSeed,
              original.captureMode == candidate.captureMode, original.changes == candidate.changes else { throw EventRuleError.invalidTransition }
        guard original.status == .happening || candidate.status != .happening else { throw EventRuleError.invalidTransition }
        var next = candidate
        if next.status == .happening { next.endedAt = nil }
        if original.status == .happening && next.status != .happening && next.captureMode == .realtime && next.endedAt == nil { next.endedAt = now }
        next.updatedAt = now
        try validate(next)
        return next
    }

    static func validate(_ event: LifeEvent) throws {
        if event.status == .happening && event.endedAt != nil { throw EventRuleError.invalidTransition }
        if event.timePrecision == .unknown && (event.startedAt != nil || event.endedAt != nil || event.localDate != nil) { throw EventRuleError.invalidTime }
        if event.timePrecision != .unknown && event.startedAt == nil { throw EventRuleError.invalidTime }
        if event.timePrecision == .dateOnly && event.localDate == nil { throw EventRuleError.invalidTime }
        if event.timePrecision != .dateOnly && event.localDate != nil { throw EventRuleError.invalidTime }
        if let start = event.startedAt, let end = event.endedAt, end < start { throw EventRuleError.invalidTime }
        if event.captureMode == .retrospective && event.status == .happening { throw EventRuleError.invalidStatus }
    }
}
