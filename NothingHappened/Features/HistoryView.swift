import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var store: EventStore
    @State private var month = Date()
    @State private var selectedDay: Date?
    var open: (UUID) -> Void
    var back: () -> Void
    private var shown: [LifeEvent] {
        store.events.filter { event in
            Calendar.current.isDate(event.displayDate, equalTo: month, toGranularity: .month)
            && (selectedDay.map { day in Calendar.current.isDate(event.displayDate, inSameDayAs: day) } ?? true)
        }
            .sorted { $0.displayDate > $1.displayDate }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 25) {
            Button("‹ 返回", action: back).font(serif(14))
            Text("证据").font(serif(28))
            Text("Evidence.").font(serif(15)).italic().foregroundStyle(Palette.muted)
            HStack {
                Button("‹") { changeMonth(-1) }
                Spacer()
                Menu {
                    ForEach(1...12, id: \.self) { number in
                        Button(Calendar.current.monthSymbols[number - 1]) {
                            if let date = Calendar.current.date(from: DateComponents(year: Calendar.current.component(.year, from: month), month: number, day: 1)) {
                                month = date; selectedDay = nil
                            }
                        }
                    }
                } label: { Text(month, format: .dateTime.year().month(.wide)).font(serif(15)) }
                Spacer()
                Button("›") { changeMonth(1) }
            }.font(serif(23)).padding(.vertical, 12)
            MonthCalendar(month: month, selectedDay: $selectedDay, eventDates: store.events.filter { $0.timePrecision != .unknown }.map(\.displayDate))
            ScrollView {
                LazyVStack(spacing: 0) {
                    if selectedDay != nil {
                        Button("显示整月") { selectedDay = nil }.font(serif(12)).foregroundStyle(Palette.muted).frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 8)
                    }
                    ForEach(shown) { event in
                        Button { open(event.id) } label: {
                            HStack(spacing: 15) {
                                Group {
                                    if event.timePrecision == .unknown { Text("？") }
                                    else { Text(event.displayDate, format: .dateTime.day()) }
                                }.font(serif(13)).frame(width: 25)
                                Text(event.status == .changed ? "○ ─── ∿∿∿ ─── ◉" : event.status == .happening ? "○ ─── ∿∿∿ ···" : "○ ─── ∿∿∿ ─── ○")
                                    .font(serif(16)).minimumScaleFactor(0.7).lineLimit(1)
                                Spacer(minLength: 0)
                                if let duration = event.duration { Text(durationLabel(duration)).font(serif(11)).foregroundStyle(Palette.faint) }
                            }.padding(.vertical, 20).overlay(alignment: .bottom) { Palette.divider.frame(height: 0.5) }
                        }.buttonStyle(.plain)
                    }
                }
            }
            Text("无事发生过很多次。\nNothing happened, many times.").font(serif(13)).foregroundStyle(Palette.muted).lineSpacing(6)
        }.padding(30).paper()
    }
    private func changeMonth(_ offset: Int) {
        month = Calendar.current.date(byAdding: .month, value: offset, to: month) ?? month
        selectedDay = nil
    }
}

private struct MonthCalendar: View {
    var month: Date
    @Binding var selectedDay: Date?
    var eventDates: [Date]
    private var calendar: Calendar { .current }
    private var first: Date { calendar.date(from: calendar.dateComponents([.year, .month], from: month)) ?? month }
    private var dayCount: Int { calendar.range(of: .day, in: .month, for: first)?.count ?? 30 }
    private var leading: Int { (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7 }
    var body: some View {
        VStack(spacing: 10) {
            HStack {
                ForEach(0..<7, id: \.self) { index in
                    let weekday = (calendar.firstWeekday - 1 + index) % 7
                    Text(calendar.veryShortStandaloneWeekdaySymbols[weekday])
                        .font(serif(11)).foregroundStyle(Palette.faint).frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 7) {
                ForEach(0..<(leading + dayCount), id: \.self) { slot in
                    if slot < leading { Color.clear.frame(height: 30) }
                    else if let date = calendar.date(byAdding: .day, value: slot - leading, to: first) {
                        let selected = selectedDay.map { calendar.isDate($0, inSameDayAs: date) } ?? false
                        let hasEvent = eventDates.contains { calendar.isDate($0, inSameDayAs: date) }
                        Button { selectedDay = selected ? nil : date } label: {
                            VStack(spacing: 2) {
                                Text("\(slot - leading + 1)").font(serif(12))
                                Circle().fill(hasEvent ? Palette.line : .clear).frame(width: 2.5, height: 2.5)
                            }.frame(maxWidth: .infinity).frame(height: 30)
                                .background(selected ? Palette.secondary : .clear)
                        }.buttonStyle(.plain)
                    }
                }
            }
        }.accessibilityElement(children: .contain)
    }
}

private func durationLabel(_ seconds: TimeInterval) -> String {
    if seconds < 60 { return "不足 1 分钟" }
    if seconds < 3600 { return "\(Int(seconds / 60)) 分钟" }
    if seconds < 86400 { return "\(Int(seconds / 3600)) 小时" }
    return "\(Int(seconds / 86400)) 天"
}

struct DetailView: View {
    var event: LifeEvent
    var back: () -> Void
    var edit: () -> Void
    var deleted: () -> Void
    @State private var confirmDelete = false
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack { Button("‹ 返回", action: back); Spacer(); Button("编辑", action: edit) }.font(serif(14))
            Group {
                if event.timePrecision == .unknown { Text("发生时间不确定") }
                else { Text(event.displayDate, format: .dateTime.year().month().day()) }
            }.font(serif(13)).foregroundStyle(Palette.muted)
            HStack { Spacer(); OrganicCircle(seeds: [event.visualSeed], changes: event.changes.count); Spacer() }
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    if let initial = event.initialState { section("起初", initial) }
                    if let description = event.description { section("发生了什么", description) }
                    TimelineContentForDetail(changes: event.changes)
                    if let final = event.finalState { section("最后", final) }
                    Text(event.status == .unchanged ? "一切都和之前一样。" : event.status == .changed ? "有些不同了。" : "仍在发生。")
                        .font(serif(16)).padding(.top, 15)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            Button("删除这件事", role: .destructive) { confirmDelete = true }.font(serif(13)).frame(maxWidth: .infinity)
        }.padding(30).paper()
            .confirmationDialog("删除这件事？", isPresented: $confirmDelete) {
                Button("删除", role: .destructive, action: deleted)
            } message: { Text("此操作无法撤销。") }
    }
    private func section(_ title: String, _ content: String) -> some View {
        VStack(alignment: .leading, spacing: 10) { Text(title).font(serif(12)).foregroundStyle(Palette.muted); Text(content).font(serif(17)) }
    }
}

private struct TimelineContentForDetail: View {
    var changes: [EventChange]
    var body: some View {
        ForEach(changes.sorted { $0.timestamp < $1.timestamp }) { change in
            HStack(alignment: .top, spacing: 16) {
                Text(change.timestamp, format: .dateTime.hour().minute()).font(serif(12)).foregroundStyle(Palette.muted)
                Text(change.content ?? "一瞬间").font(serif(16))
            }
        }
    }
}

struct EditView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var event: LifeEvent
    var save: (LifeEvent) -> Void
    private var invalidDates: Bool {
        guard let start = event.startedAt, let end = event.endedAt else { return false }
        return end < start
    }
    init(event: LifeEvent, save: @escaping (LifeEvent) -> Void) { _event = State(initialValue: event); self.save = save }
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Button("×") { dismiss() }.font(serif(28))
            Text("编辑事件").font(serif(27))
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    editField("起初", value: $event.initialState)
                    editField("发生了什么", value: $event.description)
                    editField("最后", value: $event.finalState)
                    if event.captureMode == .retrospective {
                        Picker("时间精度", selection: $event.timePrecision) {
                            Text("精确时间").tag(TimePrecision.exact)
                            Text("大致时间").tag(TimePrecision.approximate)
                            Text("仅日期").tag(TimePrecision.dateOnly)
                            Text("不确定").tag(TimePrecision.unknown)
                        }
                    }
                    if event.timePrecision != .unknown {
                        DatePicker("开始时间", selection: Binding(get: { event.startedAt ?? event.createdAt }, set: { event.startedAt = $0 }), displayedComponents: event.timePrecision == .dateOnly ? [.date] : [.date, .hourAndMinute])
                    }
                    if event.endedAt != nil {
                        DatePicker("结束时间", selection: Binding(get: { event.endedAt ?? Date() }, set: { event.endedAt = $0 }), displayedComponents: [.date, .hourAndMinute])
                    }
                    Picker("状态", selection: $event.status) {
                        Text("正在发生").tag(EventStatus.happening)
                        Text("和之前一样").tag(EventStatus.unchanged)
                        Text("有些不同了").tag(EventStatus.changed)
                    }
                }.font(serif(15))
            }
            if invalidDates {
                Text("结束时间不能早于开始时间。").font(serif(12)).foregroundStyle(Palette.muted)
            }
            Button("保存") {
                if event.timePrecision == .unknown { event.startedAt = nil; event.endedAt = nil }
                if event.status == .happening { event.endedAt = nil }
                if event.status != .happening && event.captureMode == .realtime && event.endedAt == nil { event.endedAt = Date() }
                save(event)
            }.font(serif(17)).frame(maxWidth: .infinity).padding(16).overlay(Rectangle().stroke(Palette.line, lineWidth: 0.8))
                .disabled(invalidDates)
        }.padding(30).paper()
    }
    private func editField(_ title: String, value: Binding<String?>) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(serif(12)).foregroundStyle(Palette.muted)
            TextField("可留空", text: Binding(get: { value.wrappedValue ?? "" }, set: { value.wrappedValue = $0.nilIfBlank }), axis: .vertical).lineLimit(2...5)
            Palette.divider.frame(height: 1)
        }
    }
}
