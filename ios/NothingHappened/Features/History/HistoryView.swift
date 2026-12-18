import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var store: EventStore
    @Binding var month: Date
    @Binding var selectedDay: Date?
    var open: (UUID) -> Void
    var back: () -> Void
    private var shown: [LifeEvent] {
        store.events.filter { event in
            Calendar.current.isDate(event.displayDate, equalTo: month, toGranularity: .month)
            && (selectedDay.map { day in event.timePrecision != .unknown && Calendar.current.isDate(event.displayDate, inSameDayAs: day) } ?? true)
        }
            .sorted { a, b in
                if a.timePrecision == .unknown && b.timePrecision != .unknown { return false }
                if b.timePrecision == .unknown && a.timePrecision != .unknown { return true }
                return a.displayDate > b.displayDate
            }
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
                                if event.timePrecision == .unknown { Text("时间不确定").font(serif(11)).foregroundStyle(Palette.faint) }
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


func durationLabel(_ seconds: TimeInterval) -> String {
    if seconds < 60 { return "不足 1 分钟" }
    if seconds < 3600 { return "\(Int(seconds / 60)) 分钟" }
    if seconds < 86400 { return "\(Int(seconds / 3600)) 小时" }
    return "\(Int(seconds / 86400)) 天"
}

