import SwiftUI
import UIKit

enum ActiveSelection {
    static func resolved(_ id: UUID?, in events: [LifeEvent]) -> UUID? {
        guard !events.isEmpty else { return nil }
        return events.contains(where: { $0.id == id }) ? id : events.last?.id
    }
    static func adjacent(_ id: UUID?, in events: [LifeEvent], step: Int) -> UUID? {
        guard let index = events.firstIndex(where: { $0.id == id }) else { return resolved(id, in: events) }
        return events[min(max(index + step, 0), events.count - 1)].id
    }
    static func afterRemoval(_ id: UUID?, removed: UUID, from events: [LifeEvent]) -> UUID? {
        guard id == removed else { return resolved(id, in: events.filter { $0.id != removed }) }
        guard let index = events.firstIndex(where: { $0.id == removed }) else { return nil }
        if index + 1 < events.count { return events[index + 1].id }
        return index > 0 ? events[index - 1].id : nil
    }
}

struct HomeView: View {
    @EnvironmentObject private var store: EventStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var selectedEventID: UUID?
    var entryStarts: [UUID: Date] = [:]
    var ripples: [UUID: CircleRipple] = [:]
    var quickCreate: () -> Void
    var circlePaused = false
    var create: () -> Void
    var retrospective: () -> Void
    var open: (UUID) -> Void
    var resolve: (UUID) -> Void
    var history: () -> Void
    var settings: () -> Void
    @State private var transitionFrom: UUID?
    @State private var transitionDirection = 0
    @State private var transitionOpacity = 0.0
    @State private var transitionToken = UUID()

    private var active: [LifeEvent] { store.active }
    private var current: LifeEvent? { active.first { $0.id == ActiveSelection.resolved(selectedEventID, in: active) } }
    private func ordered(_ event: LifeEvent) -> [LifeEvent] { [event] + active.filter { $0.id != event.id }.prefix(2) }
    private func summary(_ event: LifeEvent) -> String {
        let value = (event.description ?? "").split(whereSeparator: \.isWhitespace).joined(separator: " ")
        if !value.isEmpty { return value.count > 18 ? String(value.prefix(18)) + "…" : value }
        guard let start = event.startedAt else { return "时间不确定" }
        let clock = start.formatted(.dateTime.hour().minute())
        if Calendar.current.isDateInToday(start) { return "\(clock) 开始" }
        if Calendar.current.isDateInYesterday(start) { return "昨日 \(clock) 开始" }
        return "\(start.formatted(.dateTime.month().day())) \(clock) 开始"
    }
    private func select(_ step: Int) {
        guard let id = current?.id, let next = ActiveSelection.adjacent(id, in: active, step: step), next != id else { return }
        transitionFrom = id
        transitionDirection = step
        let token = UUID(); transitionToken = token
        transitionOpacity = reduceMotion ? 0 : 1
        if reduceMotion { selectedEventID = next }
        else { withAnimation(.easeInOut(duration: 0.24)) { selectedEventID = next; transitionOpacity = 0 } }
        UISelectionFeedbackGenerator().selectionChanged()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(240))
            if transitionToken == token { transitionFrom = nil }
        }
    }
    private func swipe(_ value: DragGesture.Value) {
        let x = value.translation.width, y = value.translation.height
        guard abs(x) >= 40, abs(x) > abs(y) * 1.5 else { return }
        if active.isEmpty { if x < 0 { history() }; return }
        if active.count > 1 { select(x < 0 ? 1 : -1) }
    }
    private func circle(_ event: LifeEvent) -> some View {
        let outlines = ordered(event)
        return OrganicCircle(seeds: outlines.map(\.visualSeed), eventIDs: outlines.map(\.id), paused: circlePaused,
                             entryStarts: entryStarts, ripples: ripples)
    }

    var body: some View {
        VStack {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Date.now, format: .dateTime.year().month().day()).font(serif(12))
                    Text(Date.now, format: .dateTime.weekday(.wide)).font(serif(12))
                }.foregroundStyle(Palette.muted)
                Spacer()
                Menu {
                    Button("证据 · Evidence", action: history)
                    Button("事后记录", action: retrospective)
                    Button("设置", action: settings)
                } label: { Text("···").font(serif(25)).frame(width: 44, height: 32) }.accessibilityLabel("菜单")
            }
            Group {
                if let event = current {
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        Button { open(event.id) } label: {
                            VStack(spacing: 16) {
                                ZStack {
                                    if let old = transitionFrom, let previous = active.first(where: { $0.id == old }), !reduceMotion {
                                        circle(previous).opacity(transitionOpacity)
                                    }
                                    circle(event).opacity(transitionFrom == nil ? 1 : 1 - transitionOpacity)
                                }
                                Text("正 在 发 生").font(serif(27)).tracking(4)
                                Text("Happening.").font(serif(15)).italic().foregroundStyle(Palette.muted)
                            }
                        }.buttonStyle(.plain)
                        .simultaneousGesture(MagnificationGesture().onEnded { if $0 < 0.72 { resolve(event.id) } })
                        if active.count > 1 {
                            Text(summary(event)).font(serif(14)).foregroundStyle(Palette.muted).lineLimit(1)
                                .id(event.id).transition(.opacity.combined(with: .offset(x: CGFloat(transitionDirection * 7))))
                                .padding(.top, 18)
                        }
                        TimelineView(.periodic(from: .now, by: 60)) { context in
                            Text(elapsed(event, at: context.date)).font(serif(12)).foregroundStyle(Palette.faint).padding(.top, 12)
                        }
                        if active.count > 1 {
                            let index = active.firstIndex(where: { $0.id == event.id }) ?? 0
                            HStack(spacing: 12) {
                                Button("‹") { select(-1) }.disabled(index == 0).accessibilityLabel("上一件事")
                                Text("\(index + 1) / \(active.count)").frame(minWidth: 44)
                                Button("›") { select(1) }.disabled(index == active.count - 1).accessibilityLabel("下一件事")
                            }.font(serif(12)).foregroundStyle(Palette.faint)
                                .buttonStyle(.plain).padding(.top, 8)
                        }
                        Spacer(minLength: 0)
                    }
                } else {
                    VStack(spacing: 19) {
                        Spacer(minLength: 0)
                        Button(action: create) {
                            VStack(spacing: 19) {
                                OrganicCircle(paused: circlePaused)
                                Text("无 事 发 生").font(serif(27)).tracking(4)
                                Text("Nothing happened.").font(serif(15)).italic().foregroundStyle(Palette.muted)
                            }
                        }.buttonStyle(.plain)
                            .highPriorityGesture(LongPressGesture(minimumDuration: 0.7).onEnded { _ in quickCreate() })
                        Spacer(minLength: 0)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .highPriorityGesture(DragGesture(minimumDistance: 20).onEnded(swipe))
            if let event = current {
                HStack {
                    Button("继续记录") { open(event.id) }
                    Spacer()
                    Button("归于平静") { resolve(event.id) }
                }.font(serif(15))
                Button("＋ 另起一事", action: create).font(serif(12)).foregroundStyle(Palette.muted).padding(.top, 25)
            } else {
                Button("轻触以扰动", action: create).font(serif(13)).foregroundStyle(Palette.muted)
            }
        }
        .padding(.horizontal, 30).padding(.top, 20).padding(.bottom, 38)
    }
}
