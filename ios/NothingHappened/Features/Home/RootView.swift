import SwiftUI
import UIKit
import LocalAuthentication

private enum Page { case home, history, detail(UUID), happening(UUID), settings }
private enum Modal: Identifiable {
    case create, retrospective, resolve(UUID), change(UUID), edit(UUID)
    var id: String { String(describing: self) }
}

struct RootView: View {
    @EnvironmentObject private var store: EventStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("appLockEnabled") private var lockEnabled = false
    @State private var isLocked = UserDefaults.standard.bool(forKey: "appLockEnabled")
    @State private var isAuthenticating = false
    @State private var page: Page = .home
    @State private var selectedEventID: UUID?
    @State private var historyMonth = Date()
    @State private var historyDay: Date?
    @State private var submitting = false
    @State private var settlementToken = UUID()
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
            if isLocked { privacyCover(unlock: true) }
            else { switch page {
            case .home: HomeView(selectedEventID: $selectedEventID, entryStarts: entryStarts, ripples: ripples, quickCreate: quickCreate, circlePaused: modal != nil || settlingSeed != nil, create: { modal = .create }, retrospective: { modal = .retrospective }, open: { page = .happening($0) }, resolve: { modal = .resolve($0) }, history: { page = .history }, settings: { page = .settings })
            case .history: HistoryView(month: $historyMonth, selectedDay: $historyDay, open: { page = .detail($0) }, back: { page = .home })
            case .settings: SettingsView(lockEnabled: $lockEnabled, authenticate: authenticate, erased: { selectedEventID = nil; page = .home; entryStarts = [:]; ripples = [:] }, back: { page = .home })
            case .detail(let id):
                if let event = store.events.first(where: { $0.id == id }) {
                    DetailView(event: event, back: { page = .history }, edit: { modal = .edit(id) }, deleted: { let before = store.active; if perform({ store.delete(id) }) { updateSelection(afterRemoving: id, from: before); page = .history; submitting = false } })
                }
            case .happening(let id):
                if let event = store.events.first(where: { $0.id == id }) {
                    HappeningView(event: event, entryStarts: entryStarts, ripples: ripples, circlePaused: modal != nil || settlingSeed != nil, back: { page = .home }, add: { modal = .change(id) }, resolve: { modal = .resolve(id) })
                }
            }
            }
            if !isLocked, let settlingSeed {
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
                .contentShape(Rectangle())
                .onTapGesture {}
            }
        }
        .overlay { if scenePhase != .active { privacyCover(unlock: false) } }
        .onChange(of: scenePhase) { _, phase in if phase == .background && lockEnabled { isLocked = true } }
        .onAppear { selectedEventID = ActiveSelection.resolved(selectedEventID, in: store.active) }
        .onChange(of: store.active.map(\.id)) { _, ids in
            if ids.isEmpty { selectedEventID = nil }
            else if !ids.contains(selectedEventID ?? UUID()) { selectedEventID = store.active.last?.id }
        }
        .alert(store.errorMessage ?? "", isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })) { if store.canRetryLoad { Button("重新读取") { store.retryLoad() } }; Button("好") {} }
        .sheet(item: $modal, onDismiss: startPendingAnimations) { item in
            ZStack {
            switch item {
            case .create: CreateView(start: { if let id = performCreate($0) { selectedEventID = id; pendingEntry = id; UIImpactFeedbackGenerator(style: .light).impactOccurred(); modal = nil } }, retrospective: { modal = .retrospective })
            case .retrospective: RetrospectiveView(save: { a,b,c,status,date,precision in
                if perform({ store.createRetrospective(initial: a, description: b, final: c, status: status, date: date, precision: precision) }) { modal = nil }
            })
            case .resolve(let id): ResolveView(resolve: { status, text in
                let seed = store.events.first(where: { $0.id == id })?.visualSeed
                let before = store.active
                if perform({ store.resolve(id, as: status, final: text) }) {
                    updateSelection(afterRemoving: id, from: before)
                    UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                    modal = nil; page = .home
                    if let seed, store.active.isEmpty { beginSettlement(seed: seed, changed: status == .changed) }
                }
            })
            case .change(let id): ChangeView(save: { text in if perform({ store.addChange(to: id, text: text) }) { pendingRipple = (id, store.events.first(where: { $0.id == id })?.changes.count ?? 0); UIImpactFeedbackGenerator(style: .soft).impactOccurred(); modal = nil } })
            case .edit(let id):
                if let event = store.events.first(where: { $0.id == id }) {
                    EditView(event: event, save: { candidate in if perform({ store.replace(candidate) }) { modal = nil } })
                }
            }
            if scenePhase != .active || isLocked { privacyCover(unlock: false) }
            }
        }
    }

    private func privacyCover(unlock: Bool) -> some View {
        VStack(spacing: 20) {
            Spacer()
            if unlock {
                Button { authenticate { if $0 { isLocked = false } } } label: {
                    Circle().stroke(Palette.line, lineWidth: 0.9).frame(width: 98, height: 98)
                }.accessibilityLabel("解锁")
            } else {
                Circle().stroke(Palette.line, lineWidth: 0.9).frame(width: 98, height: 98)
            }
            Text("无 事 发 生").font(serif(27)).tracking(4)
            Text("Nothing happened.").font(serif(15)).italic().foregroundStyle(Palette.muted)
            if unlock { Button("轻触以解锁") { authenticate { if $0 { isLocked = false } } }.font(serif(14)).padding(.top, 30) }
            Spacer()
        }.frame(maxWidth: .infinity, maxHeight: .infinity).background(Palette.background).accessibilityAddTraits(unlock ? [] : .isModal)
    }
    private func authenticate(_ completion: @escaping (Bool) -> Void) {
        guard !isAuthenticating else { return }
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            store.errorMessage = "请先设置设备锁屏保护。"; completion(false); return
        }
        isAuthenticating = true
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "访问无事发生") { success, _ in
            Task { @MainActor in isAuthenticating = false; completion(success) }
        }
    }

    private func perform(_ action: () -> Bool) -> Bool {
        guard !submitting else { return false }
        submitting = true
        let success = action()
        if !success { submitting = false }
        return success
    }
    private func performCreate(_ text: String) -> UUID? {
        guard !submitting else { return nil }
        submitting = true
        let id = store.create(text)
        if id == nil { submitting = false }
        return id
    }
    private func updateSelection(afterRemoving id: UUID, from previous: [LifeEvent]) {
        selectedEventID = ActiveSelection.afterRemoval(selectedEventID, removed: id, from: previous)
    }
    private func quickCreate() {
        if let id = performCreate("") {
            selectedEventID = id
            entryStarts[id] = .now
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            submitting = false
        }
    }

    private func startPendingAnimations() {
        submitting = false
        if let id = pendingEntry { entryStarts[id] = .now; pendingEntry = nil }
        if let (id, count) = pendingRipple {
            ripples[id] = CircleRipple(startedAt: .now, changesCount: count)
            pendingRipple = nil
        }
    }

    private func beginSettlement(seed: Int, changed: Bool) {
        guard !reduceMotion else { return }
        let token = UUID(); settlementToken = token
        settlingSeed = seed
        settlingChanged = changed
        settleProgress = 0
        withAnimation(.easeInOut(duration: 2.4)) { settleProgress = 1 }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_450_000_000)
            if settlementToken == token { settlingSeed = nil }
        }
    }

}
