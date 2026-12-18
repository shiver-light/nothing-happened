import SwiftUI

struct MonthCalendar: View {
    var month: Date
    @Binding var selectedDay: Date?
    var marks: [Date: EventDayProjection.Mark]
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
                        let mark = marks[date]
                        Button { selectedDay = selected ? nil : date } label: {
                            VStack(spacing: 2) {
                                Text("\(slot - leading + 1)").font(serif(12))
                                Group {
                                    if mark == .activity { Circle().stroke(Palette.line, lineWidth: 0.7).frame(width: 4, height: 4) }
                                    else if mark == .continuation { Circle().fill(Palette.line).frame(width: 2.5, height: 2.5) }
                                    else { Color.clear.frame(width: 4, height: 4) }
                                }
                            }.frame(maxWidth: .infinity).frame(height: 30)
                                .background(selected ? Palette.secondary : .clear)
                        }.buttonStyle(.plain)
                    }
                }
            }
        }.accessibilityElement(children: .contain)
    }
}

