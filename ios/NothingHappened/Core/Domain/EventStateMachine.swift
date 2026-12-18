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
        if event.timePrecision == .dateOnly {
            guard let localDate = event.localDate else { throw EventRuleError.invalidTime }
            let parts = localDate.split(separator: "-").compactMap { Int($0) }
            guard parts.count == 3, let parsed = Calendar(identifier: .gregorian).date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2])) else { throw EventRuleError.invalidTime }
            let actual = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: parsed)
            guard actual.year == parts[0], actual.month == parts[1], actual.day == parts[2] else { throw EventRuleError.invalidTime }
        }
        if event.timePrecision != .dateOnly && event.localDate != nil { throw EventRuleError.invalidTime }
        if let start = event.startedAt, let end = event.endedAt, end < start { throw EventRuleError.invalidTime }
        if event.captureMode == .retrospective && event.status == .happening { throw EventRuleError.invalidStatus }
    }
}

// Presentation only. These values never become EventChange records.
enum EmptyChangeText {
    static let words = ["一瞬间", "片刻", "须臾", "此刻", "刹那", "一晃", "转瞬", "一眨眼", "这一刻", "忽然", "微澜", "一次呼吸"]
    static func display(_ change: EventChange) -> String {
        if let text = change.content?.nilIfBlank { return text }
        var hash: UInt32 = 2_166_136_261
        for byte in change.id.uuidString.lowercased().utf8 { hash = (hash ^ UInt32(byte)) &* 16_777_619 }
        return words[Int(hash % UInt32(words.count))]
    }
}

enum EventDayProjection {
    enum Mark { case activity, continuation }
    static func mark(_ event: LifeEvent, on day: Date, now: Date = .now, calendar: Calendar = .current) -> Mark? {
        guard event.timePrecision != .unknown else { return nil }
        let target = calendar.startOfDay(for: day)
        let today = calendar.startOfDay(for: now)
        guard target <= today else { return nil }
        guard event.startedAt != nil else { return nil }
        let first = calendar.startOfDay(for: event.displayDate)
        let last: Date
        if let end = event.endedAt { last = calendar.startOfDay(for: end) }
        else if event.status == .happening { last = today }
        else { last = first }
        guard target >= first, target <= last else { return nil }
        if target == first || (event.endedAt.map { calendar.isDate($0, inSameDayAs: day) } ?? false)
            || event.changes.contains(where: { calendar.isDate($0.timestamp, inSameDayAs: day) }) { return .activity }
        return .continuation
    }
    static func events(_ events: [LifeEvent], on day: Date, now: Date = .now, calendar: Calendar = .current) -> [LifeEvent] {
        events.filter { mark($0, on: day, now: now, calendar: calendar) != nil }
    }
    static func gapDays(_ earlier: Date, _ later: Date, calendar: Calendar = .current) -> Int {
        max(0, (calendar.dateComponents([.day], from: calendar.startOfDay(for: earlier), to: calendar.startOfDay(for: later)).day ?? 0) - 1)
    }
    static func gapText(_ days: Int) -> String? {
        guard days > 0 else { return nil }
        let names = ["", "一", "两", "三", "四", "五", "六", "七", "八", "九", "十"]
        let number = days <= 10 ? names[days] : days < 20 ? "十" + (days % 10 == 0 ? "" : names[days % 10]) : "\(days)"
        return "其间，\(number)天无事发生。"
    }
}
