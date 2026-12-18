import SwiftUI

struct HappeningView: View {
    var event: LifeEvent
    var entryStarts: [UUID: Date] = [:]
    var ripples: [UUID: CircleRipple] = [:]
    var circlePaused = false
    var back: () -> Void
    var add: () -> Void
    var resolve: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 25) {
            BackButton(action: back)
            HStack { Spacer(); OrganicCircle(seeds: [event.visualSeed], eventIDs: [event.id], paused: circlePaused, entryStarts: entryStarts, ripples: ripples)
                .simultaneousGesture(MagnificationGesture().onEnded { if $0 < 0.72 { resolve() } }); Spacer() }
            Text("正在发生").font(serif(27))
            TimelineView(.periodic(from: .now, by: 60)) { context in
                Text(elapsed(event, at: context.date)).font(serif(12)).foregroundStyle(Palette.faint)
            }
            if let description = event.description { Text(description).font(serif(17)).padding(.top, 12) }
            Rectangle().fill(Palette.divider).frame(height: 1)
            ScrollView { TimelineContent(event: event) }
            Button("＋ 继续记录", action: add).font(serif(16))
            PrimaryButton("归于平静", action: resolve)
        }.padding(30).paper()
    }
}

