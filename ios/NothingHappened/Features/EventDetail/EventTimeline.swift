import SwiftUI

struct TimelineContentForDetail: View {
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

