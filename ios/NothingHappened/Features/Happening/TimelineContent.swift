import SwiftUI

struct TimelineContent: View {
    var event: LifeEvent
    var body: some View {
        VStack(alignment: .leading, spacing: 23) {
            ForEach(event.changes.sorted { $0.timestamp < $1.timestamp }) { change in
                HStack(alignment: .top, spacing: 18) {
                    Text(change.timestamp, format: .dateTime.hour().minute()).font(serif(12)).foregroundStyle(Palette.muted).frame(width: 42, alignment: .leading)
                    Circle().stroke(Palette.line, lineWidth: 0.8).frame(width: 5, height: 5).padding(.top, 5)
                    Text(EmptyChangeText.display(change)).font(serif(16))
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
