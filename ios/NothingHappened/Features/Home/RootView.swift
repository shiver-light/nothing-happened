import SwiftUI
import UIKit

private enum Page { case home, history, detail(UUID), happening(UUID), settings }
private enum Modal: Identifiable {
    case create, retrospective, resolve(UUID), change(UUID), edit(UUID)
    var id: String { String(describing: self) }
}

struct RootView: View {
    @EnvironmentObject private var store: EventStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var page: Page = .home
    @State private var modal: Modal?
    @State private var settlingSeed: Int?
    @State private var settlingChanged = false
    @State private var settleProgress: CGFloat = 0
    @State private var entryStarts: [UUID: Date] = [:]
    @State private var ripples: [UUID: CircleRipple] = [:]
    @State private var pendingEntry: UUID?
    @State private var pendingRipple: (UUID, Int)?

    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()
            switch page {
            case .home: HomeView(entryStarts: entryStarts, ripples: ripples, quickCreate: quickCreate, circlePaused: modal != nil, create: { modal = .create }, retrospective: { modal = .retrospective }, open: { page = .happening($0) }, resolve: { modal = .resolve($0) }, history: { page = .history }, settings: { page = .settings })
            case .history: HistoryView(open: { page = .detail($0) }, back: { page = .home })
            case .settings: SettingsView(back: { page = .home })
            case .detail(let id):
                if let event = store.events.first(where: { $0.id == id }) {
                    DetailView(event: event, back: { page = .history }, edit: { modal = .edit(id) }, deleted: { if store.delete(id) { page = .history } })
                }
            case .happening(let id):
                if let event = store.events.first(where: { $0.id == id }) {
                    HappeningView(event: event, entryStarts: entryStarts, ripples: ripples, circlePaused: modal != nil, back: { page = .home }, add: { modal = .change(id) }, resolve: { modal = .resolve(id) })
                }
            }
            if let settlingSeed {
                VStack(spacing: 18) {
                    Spacer()
                    OrganicCircle(seeds: [settlingSeed], turbulence: 1 - settleProgress,
                                  displacement: CGFloat(OrganicMath.settlementDisplacement(progress: Double(settleProgress), changed: settlingChanged)))
                    Text("无 事 发 生").font(serif(27)).tracking(4).opacity(Double(settleProgress))
                    Text("Nothing happened.").font(serif(15)).italic().foregroundStyle(Palette.muted).opacity(Double(settleProgress))
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Palette.background)
                .allowsHitTesting(false)
            }
        }
        .alert(store.errorMessage ?? "", isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })) { Button("重试") { store.retryLoad() }; Button("好") {} }
        .sheet(item: $modal, onDismiss: startPendingAnimations) { item in
            switch item {
            case .create: CreateView(start: { if store.create($0) { pendingEntry = store.events.last?.id; UIImpactFeedbackGenerator(style: .light).impactOccurred(); modal = nil } }, retrospective: { modal = .retrospective })
            case .retrospective: RetrospectiveView(save: { a,b,c,status,date,precision in
                if store.createRetrospective(initial: a, description: b, final: c, status: status, date: date, precision: precision) { modal = nil }
            })
            case .resolve(let id): ResolveView(resolve: { status, text in
                let seed = store.events.first(where: { $0.id == id })?.visualSeed
                if store.resolve(id, as: status, final: text) {
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                    modal = nil; page = .home
                    if let seed, store.active.isEmpty { beginSettlement(seed: seed, changed: status == .changed) }
                }
            })
            case .change(let id): ChangeView(save: { if store.addChange(to: id, text: $0) { pendingRipple = (id, store.events.first(where: { $0.id == id })?.changes.count ?? 0); UIImpactFeedbackGenerator(style: .soft).impactOccurred(); modal = nil } })
            case .edit(let id):
                if let event = store.events.first(where: { $0.id == id }) {
                    EditView(event: event, save: { if store.replace($0) { modal = nil } })
                }
            }
        }
    }

    private func quickCreate() {
        if store.create("") {
            if let id = store.events.last?.id { entryStarts[id] = .now }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
    }

    private func startPendingAnimations() {
        if let id = pendingEntry { entryStarts[id] = .now; pendingEntry = nil }
        if let (id, count) = pendingRipple {
            ripples[id] = CircleRipple(startedAt: .now, changesCount: count)
            pendingRipple = nil
        }
    }

    private func beginSettlement(seed: Int, changed: Bool) {
        guard !reduceMotion else { return }
        settlingSeed = seed
        settlingChanged = changed
        settleProgress = 0
        withAnimation(.easeInOut(duration: 2.4)) { settleProgress = 1 }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_450_000_000)
            settlingSeed = nil
        }
    }

}
