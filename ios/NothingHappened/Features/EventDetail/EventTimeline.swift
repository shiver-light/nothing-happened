import SwiftUI

struct TimelineContentForDetail: View {
    var event: LifeEvent
    private var sorted: [EventChange] { event.changes.sorted { $0.timestamp < $1.timestamp } }
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let start = event.startedAt { Text(start, format: .dateTime.month().day()).font(serif(12)).foregroundStyle(Palette.muted) }
            ForEach(Array(sorted.enumerated()), id: \.element.id) { index, change in
                let previous = index == 0 ? event.startedAt : sorted[index - 1].timestamp
                if let previous, let gap = EventDayProjection.gapText(EventDayProjection.gapDays(previous, change.timestamp)) {
                    Text(gap).font(serif(12)).foregroundStyle(Palette.faint).padding(.vertical, 12)
                }
                if previous.map({ !Calendar.current.isDate($0, inSameDayAs: change.timestamp) }) ?? true {
                    Text(change.timestamp, format: .dateTime.month().day()).font(serif(12)).foregroundStyle(Palette.muted)
                }
                HStack(alignment: .top, spacing: 16) {
                    Text(change.timestamp, format: .dateTime.hour().minute()).font(serif(12)).foregroundStyle(Palette.muted)
                    Text(EmptyChangeText.display(change)).font(serif(16))
                }
            }
            if let previous = sorted.last?.timestamp ?? event.startedAt {
                let last = event.endedAt ?? (event.status == .happening ? Date.now : previous)
                if let gap = EventDayProjection.gapText(EventDayProjection.gapDays(previous, last)) {
                    Text(gap).font(serif(12)).foregroundStyle(Palette.faint).padding(.vertical, 12)
                }
            }
        }
    }
}
