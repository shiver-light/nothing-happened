import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var store: EventStore
    @Binding var month: Date
    @Binding var selectedDay: Date?
    @State private var shareURL: URL?
    var open: (UUID) -> Void
    var back: () -> Void
    private var shown: [LifeEvent] {
        let calendar = Calendar.current
        let known = store.events.filter { event in
            if let selectedDay { return EventDayProjection.mark(event, on: selectedDay) != nil }
            let first = calendar.date(from: calendar.dateComponents([.year, .month], from: month)) ?? month
            let count = calendar.range(of: .day, in: .month, for: first)?.count ?? 0
            return (0..<count).contains { offset in
                guard let day = calendar.date(byAdding: .day, value: offset, to: first) else { return false }
                return EventDayProjection.mark(event, on: day) != nil
            }
        }.sorted { $0.displayDate > $1.displayDate }
        guard selectedDay == nil else { return known }
        return known + store.events.filter { $0.timePrecision == .unknown && calendar.isDate($0.createdAt, equalTo: month, toGranularity: .month) }
    }
    private var marks: [Date: EventDayProjection.Mark] {
        let calendar = Calendar.current
        let first = calendar.date(from: calendar.dateComponents([.year, .month], from: month)) ?? month
        let count = calendar.range(of: .day, in: .month, for: first)?.count ?? 0
        var result: [Date: EventDayProjection.Mark] = [:]
        for offset in 0..<count {
            guard let day = calendar.date(byAdding: .day, value: offset, to: first) else { continue }
            let values = store.events.compactMap { EventDayProjection.mark($0, on: day) }
            if values.contains(where: { $0 == .activity }) { result[day] = .activity }
            else if !values.isEmpty { result[day] = .continuation }
        }
        return result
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
            MonthCalendar(month: month, selectedDay: $selectedDay, marks: marks)
            ScrollView {
                LazyVStack(spacing: 0) {
                    if selectedDay != nil {
                        HStack {
                            Button("显示整月") { selectedDay = nil }
                            Spacer()
                            Button("分享这一天 ↗") {
                                if let selectedDay { do { shareURL = try store.dayText(selectedDay) } catch { store.errorMessage = "文件暂时无法生成。" } }
                            }
                        }.font(serif(12)).foregroundStyle(Palette.muted).padding(.bottom, 8)
                    }
                    ForEach(shown) { event in
                        Button { open(event.id) } label: {
                            VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 15) {
                                Group {
                                    if event.timePrecision == .unknown { Text("？") }
                                    else { Text(selectedDay ?? event.displayDate, format: .dateTime.day()) }
                                }.font(serif(13)).frame(width: 25)
                                Text(trajectory(event))
                                    .font(serif(16)).minimumScaleFactor(0.7).lineLimit(1)
                                Spacer(minLength: 0)
                                if event.timePrecision == .unknown { Text("时间不确定").font(serif(11)).foregroundStyle(Palette.faint) }
                                if let duration = event.duration { Text(durationLabel(duration)).font(serif(11)).foregroundStyle(Palette.faint) }
                            }
                            if let selectedDay {
                                Text(dayNotes(event, on: selectedDay)).font(serif(12)).foregroundStyle(Palette.muted).lineSpacing(5)
                            }
                            }.padding(.vertical, 20).overlay(alignment: .bottom) { Palette.divider.frame(height: 0.5) }
                        }.buttonStyle(.plain)
                    }
                }
            }
            Text("无事发生过很多次。\nNothing happened, many times.").font(serif(13)).foregroundStyle(Palette.muted).lineSpacing(6)
        }.padding(30).paper()
        .sheet(item: $shareURL) { url in
            VStack(spacing: 20) {
                Text("文件包含私人记录，请妥善保管。").font(serif(14)).foregroundStyle(Palette.muted)
                ShareLink(item: url) { Text("分享文件 ↗") }
                Button("返回") { shareURL = nil }
            }.padding(30).presentationDetents([.medium]).paper()
        }
    }
    private func dayNotes(_ event: LifeEvent, on day: Date) -> String {
        let calendar = Calendar.current
        var notes: [String] = []
        let starts = event.startedAt.map { calendar.isDate($0, inSameDayAs: day) } ?? false
        let ends = event.endedAt.map { calendar.isDate($0, inSameDayAs: day) } ?? false
        if starts { notes.append("有事发生"); if let text = event.initialState ?? event.description { notes.append(text) } }
        let changes = event.changes.filter { calendar.isDate($0.timestamp, inSameDayAs: day) }.sorted { $0.timestamp < $1.timestamp }
        for change in changes { notes.append(change.timestamp.formatted(.dateTime.hour().minute()) + "  " + EmptyChangeText.display(change)) }
        if ends { notes.append(event.finalState ?? (event.status == .changed ? "有些不同了。" : "一切都和之前一样。")) }
        if !starts && !ends && changes.isEmpty { notes.append("仍在发生。始于 " + event.displayDate.formatted(.dateTime.month().day())) }
        return notes.joined(separator: "\n")
    }
    private func trajectory(_ event: LifeEvent) -> String {
        if let selectedDay, event.endedAt.map({ Calendar.current.isDate($0, inSameDayAs: selectedDay) }) != true {
            return EventDayProjection.mark(event, on: selectedDay) == .continuation ? "○ ─── ···" : "○ ─── ∿∿∿ ···"
        }
        return event.status == .changed ? "○ ─── ∿∿∿ ─── ◉" : event.status == .happening ? "○ ─── ∿∿∿ ···" : "○ ─── ∿∿∿ ─── ○"
    }
    private func changeMonth(_ offset: Int) {
        month = Calendar.current.date(byAdding: .month, value: offset, to: month) ?? month
        selectedDay = nil
    }
}


func durationLabel(_ seconds: TimeInterval) -> String {
    if seconds < 60 { return "不足 1 分钟" }
    if seconds < 3600 { return "\(Int(seconds / 60)) 分钟" }
    if seconds < 86400 { return "\(Int(seconds / 3600)) 小时" }
    return "\(Int(seconds / 86400)) 天"
}

