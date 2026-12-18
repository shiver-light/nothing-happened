import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: EventStore
    @State private var selectedActive = 0
    var create: () -> Void
    var retrospective: () -> Void
    var open: (UUID) -> Void
    var resolve: (UUID) -> Void
    var history: () -> Void
    var settings: () -> Void

    var body: some View {
        VStack {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Date.now, format: .dateTime.year().month().day()).font(serif(12))
                    Text(Date.now, format: .dateTime.weekday(.wide)).font(serif(12))
                }.foregroundStyle(Palette.muted)
                Spacer()
                Menu {
                    Button("证据 · Evidence") { history() }
                    Button("事后记录") { retrospective() }
                    Button("设置") { settings() }
                } label: { Text("···").font(serif(25)).frame(width: 44, height: 32) }
                .accessibilityLabel("菜单")
            }
            Spacer()
            if store.active.isEmpty {
                Button { create() } label: {
                    VStack(spacing: 19) {
                        OrganicCircle()
                        Text("无 事 发 生").font(serif(27)).tracking(4)
                        Text("Nothing happened.").font(serif(15)).italic().foregroundStyle(Palette.muted)
                    }
                }
                .buttonStyle(.plain)
                .highPriorityGesture(LongPressGesture(minimumDuration: 0.7).onEnded { _ in store.create("") })
            } else {
                let active = store.active
                let index = min(selectedActive, active.count - 1)
                let event = active[index]
                Button { open(event.id) } label: {
                    VStack(spacing: 16) {
                        OrganicCircle(seeds: active.map(\.visualSeed), changeCounts: active.map { $0.changes.count })
                        Text("正 在 发 生").font(serif(27)).tracking(4)
                        Text("Happening.").font(serif(15)).italic().foregroundStyle(Palette.muted)
                        TimelineView(.periodic(from: .now, by: 60)) { context in
                            Text(elapsed(event, at: context.date)).font(serif(12)).foregroundStyle(Palette.faint).padding(.top, 4)
                        }
                    }
                }.buttonStyle(.plain)
                .gesture(DragGesture(minimumDistance: 35).onEnded { value in
                    if value.translation.width < -40 { selectedActive = min(index + 1, active.count - 1) }
                    if value.translation.width > 40 { selectedActive = max(index - 1, 0) }
                })
                .simultaneousGesture(MagnificationGesture().onEnded { if $0 < 0.72 { resolve(event.id) } })
                if active.count > 1 { Text("\(index + 1) / \(active.count)").font(serif(11)).foregroundStyle(Palette.faint).padding(.top, 16) }
            }
            Spacer()
            if store.active.isEmpty {
                Button("轻触以扰动") { create() }.font(serif(13)).foregroundStyle(Palette.muted)
            } else {
                let event = store.active[min(selectedActive, store.active.count - 1)]
                HStack {
                    Button("继续记录") { open(event.id) }
                    Spacer()
                    Button("归于平静") { resolve(event.id) }
                }.font(serif(15))
                Button("＋ 另起一事") { create() }.font(serif(12)).foregroundStyle(Palette.muted).padding(.top, 25)
            }
        }
        .padding(.horizontal, 30).padding(.top, 20).padding(.bottom, 38)
        .contentShape(Rectangle())
        .simultaneousGesture(DragGesture(minimumDistance: 80).onEnded { value in
            if value.translation.width < -100 && (store.active.isEmpty || value.startLocation.x < 45) {
                history()
            }
        })
    }
}
