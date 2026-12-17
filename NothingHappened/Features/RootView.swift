import SwiftUI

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
    @State private var selectedActive = 0
    @State private var settlingSeed: Int?
    @State private var settlingChanged = false
    @State private var settleProgress: CGFloat = 0

    var body: some View {
        ZStack {
            Palette.background.ignoresSafeArea()
            switch page {
            case .home: home
            case .history: HistoryView(open: { page = .detail($0) }, back: { page = .home })
            case .settings: SettingsView(back: { page = .home })
            case .detail(let id):
                if let event = store.events.first(where: { $0.id == id }) {
                    DetailView(event: event, back: { page = .history }, edit: { modal = .edit(id) }, deleted: { store.delete(id); page = .history })
                }
            case .happening(let id):
                if let event = store.events.first(where: { $0.id == id }) {
                    HappeningView(event: event, back: { page = .home }, add: { modal = .change(id) }, resolve: { modal = .resolve(id) })
                }
            }
            if let settlingSeed {
                VStack(spacing: 18) {
                    Spacer()
                    OrganicCircle(seeds: [settlingSeed], turbulence: 1 - settleProgress,
                                  displacement: settlingChanged ? 5 * settleProgress : 0)
                    Text("无 事 发 生").font(serif(27)).tracking(4).opacity(Double(settleProgress))
                    Text("Nothing happened.").font(serif(15)).italic().foregroundStyle(Palette.muted).opacity(Double(settleProgress))
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Palette.background)
                .allowsHitTesting(false)
            }
        }
        .sheet(item: $modal) { item in
            switch item {
            case .create: CreateView(start: { store.create($0); modal = nil }, retrospective: { modal = .retrospective })
            case .retrospective: RetrospectiveView(save: { a,b,c,status,date,precision in
                store.createRetrospective(initial: a, description: b, final: c, status: status, date: date, precision: precision)
                modal = nil
            })
            case .resolve(let id): ResolveView(resolve: { status, text in
                let seed = store.events.first(where: { $0.id == id })?.visualSeed
                store.resolve(id, as: status, final: text)
                modal = nil; page = .home
                if let seed { beginSettlement(seed: seed, changed: status == .changed) }
            })
            case .change(let id): ChangeView(save: { store.addChange(to: id, text: $0); modal = nil })
            case .edit(let id):
                if let event = store.events.first(where: { $0.id == id }) {
                    EditView(event: event, save: { store.replace($0); modal = nil })
                }
            }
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

    private var home: some View {
        VStack {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Date.now, format: .dateTime.year().month().day()).font(serif(12))
                    Text(Date.now, format: .dateTime.weekday(.wide)).font(serif(12))
                }.foregroundStyle(Palette.muted)
                Spacer()
                Menu {
                    Button("证据 · Evidence") { page = .history }
                    Button("事后记录") { modal = .retrospective }
                    Button("设置") { page = .settings }
                } label: { Text("···").font(serif(25)).frame(width: 44, height: 32) }
                .accessibilityLabel("菜单")
            }
            Spacer()
            if store.active.isEmpty {
                Button { modal = .create } label: {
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
                Button { page = .happening(event.id) } label: {
                    VStack(spacing: 16) {
                        OrganicCircle(seeds: active.map(\.visualSeed), changes: active.reduce(0) { $0 + $1.changes.count })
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
                .simultaneousGesture(MagnificationGesture().onEnded { if $0 < 0.72 { modal = .resolve(event.id) } })
                if active.count > 1 { Text("\(index + 1) / \(active.count)").font(serif(11)).foregroundStyle(Palette.faint).padding(.top, 16) }
            }
            Spacer()
            if store.active.isEmpty {
                Button("轻触以扰动") { modal = .create }.font(serif(13)).foregroundStyle(Palette.muted)
            } else {
                let event = store.active[min(selectedActive, store.active.count - 1)]
                HStack {
                    Button("继续记录") { page = .happening(event.id) }
                    Spacer()
                    Button("归于平静") { modal = .resolve(event.id) }
                }.font(serif(15))
                Button("＋ 另起一事") { modal = .create }.font(serif(12)).foregroundStyle(Palette.muted).padding(.top, 25)
            }
        }
        .padding(.horizontal, 30).padding(.top, 20).padding(.bottom, 38)
        .contentShape(Rectangle())
        .simultaneousGesture(DragGesture(minimumDistance: 80).onEnded { value in
            if value.translation.width < -100 && (store.active.isEmpty || value.startLocation.x < 45) {
                page = .history
            }
        })
    }
}

private struct SettingsView: View {
    var back: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Button("‹ 返回", action: back).font(serif(14))
            Text("设置").font(serif(28)).padding(.top, 15)
            Text("Settings.").font(serif(15)).italic().foregroundStyle(Palette.muted)
            Rectangle().fill(Palette.divider).frame(height: 1).padding(.top, 15)
            Text("所有记录只保存在这台设备上。无需账号，也无需网络连接。")
                .font(serif(16)).lineSpacing(6)
            Spacer()
            Text("无事发生 · Nothing Happened").font(serif(12)).foregroundStyle(Palette.faint)
        }.padding(30).paper()
    }
}

private func elapsed(_ event: LifeEvent, at now: Date) -> String {
    guard let start = event.startedAt else { return "" }
    let minutes = max(0, Int(now.timeIntervalSince(start) / 60))
    if minutes < 1 { return "刚刚" }
    if minutes < 60 { return "\(minutes) 分钟" }
    if minutes < 1440 { return "\(minutes / 60) 小时" }
    return "\(minutes / 1440) 天"
}

struct CreateView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    var start: (String) -> Void
    var retrospective: () -> Void
    var body: some View {
        FormPage(title: "有事发生", subtitle: "Something happened.") {
            TextEditor(text: $text).scrollContentBackground(.hidden).font(serif(17))
                .overlay(alignment: .topLeading) { if text.isEmpty { Text("有什么事情发生了？").font(serif(17)).foregroundStyle(Palette.faint).padding(.top, 8).padding(.leading, 5).allowsHitTesting(false) } }
            Spacer()
            PrimaryButton("让它发生") { start(text) }
            Button("已经过去了") { retrospective() }.font(serif(14)).frame(maxWidth: .infinity).padding(.top, 15)
        }
    }
}

struct HappeningView: View {
    var event: LifeEvent
    var back: () -> Void
    var add: () -> Void
    var resolve: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 25) {
            BackButton(action: back)
            HStack { Spacer(); OrganicCircle(seeds: [event.visualSeed], changes: event.changes.count)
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

struct ResolveView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var final = ""
    var resolve: (EventStatus, String) -> Void
    var body: some View {
        FormPage(title: "有什么不同了吗？", subtitle: "Has anything changed?") {
            TextEditor(text: $final).scrollContentBackground(.hidden).font(serif(17))
                .frame(height: 150)
                .overlay(alignment: .topLeading) { if final.isEmpty { Text("最后……（可选）").foregroundStyle(Palette.faint).padding(8).allowsHitTesting(false) } }
            Spacer()
            Choice("和之前一样。", "Nothing happened.") { resolve(.unchanged, final) }
            Choice("有些不同了。", "Something changed.") { resolve(.changed, final) }
            Choice("我还不知道。", "Not yet.") { dismiss() }
        }
    }
}

struct ChangeView: View {
    @State private var text = ""
    var save: (String) -> Void
    var body: some View {
        FormPage(title: "继续记录", subtitle: "A moment in between.") {
            TextEditor(text: $text).scrollContentBackground(.hidden).font(serif(17))
                .overlay(alignment: .topLeading) { if text.isEmpty { Text("此刻发生了什么？（可留空）").foregroundStyle(Palette.faint).padding(8).allowsHitTesting(false) } }
            Spacer()
            PrimaryButton("记下此刻") { save(text) }
        }
    }
}

struct RetrospectiveView: View {
    @State private var initial = ""
    @State private var description = ""
    @State private var final = ""
    @State private var date = Date()
    @State private var precision: TimePrecision = .dateOnly
    @State private var status: EventStatus = .unchanged
    var save: (String, String, String, EventStatus, Date?, TimePrecision) -> Void
    var body: some View {
        FormPage(title: "事后记录", subtitle: "Looking back.") {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Field("起初", text: $initial)
                    Field("发生了什么", text: $description)
                    Field("最后", text: $final)
                    Picker("时间精度", selection: $precision) {
                        Text("精确时间").tag(TimePrecision.exact)
                        Text("大致时间").tag(TimePrecision.approximate)
                        Text("仅日期").tag(TimePrecision.dateOnly)
                        Text("不确定").tag(TimePrecision.unknown)
                    }.font(serif(15))
                    if precision != .unknown { DatePicker("发生时间", selection: $date, in: ...Date(), displayedComponents: precision == .dateOnly ? [.date] : [.date, .hourAndMinute]).font(serif(15)) }
                    Picker("结果", selection: $status) {
                        Text("和之前一样").tag(EventStatus.unchanged)
                        Text("有些不同了").tag(EventStatus.changed)
                    }.font(serif(15))
                }
            }
            PrimaryButton("记下这件事") { save(initial, description, final, status, precision == .unknown ? nil : date, precision) }
        }
    }
}

private struct FormPage<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    var title: String
    var subtitle: String
    var content: Content
    init(title: String, subtitle: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Button("×") { dismiss() }.font(serif(28)).accessibilityLabel("关闭")
            Text(title).font(serif(27))
            Text(subtitle).font(serif(15)).italic().foregroundStyle(Palette.muted)
            content
        }.padding(30).paper()
    }
}

private struct Field: View {
    var title: String
    @Binding var text: String
    init(_ title: String, text: Binding<String>) { self.title = title; _text = text }
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(title).font(serif(12)).foregroundStyle(Palette.muted)
            TextField("可留空", text: $text, axis: .vertical).font(serif(16)).lineLimit(2...5)
            Rectangle().fill(Palette.divider).frame(height: 1)
        }
    }
}

private struct PrimaryButton: View {
    var title: String
    var action: () -> Void
    init(_ title: String, action: @escaping () -> Void) { self.title = title; self.action = action }
    var body: some View { Button(action: action) { Text(title).font(serif(17)).frame(maxWidth: .infinity).padding(17).overlay(Rectangle().stroke(Palette.line, lineWidth: 0.8)) }.buttonStyle(.plain) }
}

private struct Choice: View {
    var title: String; var subtitle: String; var action: () -> Void
    init(_ title: String, _ subtitle: String, action: @escaping () -> Void) { self.title = title; self.subtitle = subtitle; self.action = action }
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) { Text(title).font(serif(18)); Text(subtitle).font(serif(13)).italic().foregroundStyle(Palette.muted); Rectangle().fill(Palette.divider).frame(height: 1).padding(.top, 13) }
        }.buttonStyle(.plain)
    }
}

private struct BackButton: View {
    var action: () -> Void
    var body: some View { Button("‹ 返回", action: action).font(serif(14)) }
}

private struct TimelineContent: View {
    var event: LifeEvent
    var body: some View {
        VStack(alignment: .leading, spacing: 23) {
            ForEach(event.changes.sorted { $0.timestamp < $1.timestamp }) { change in
                HStack(alignment: .top, spacing: 18) {
                    Text(change.timestamp, format: .dateTime.hour().minute()).font(serif(12)).foregroundStyle(Palette.muted).frame(width: 42, alignment: .leading)
                    Circle().stroke(Palette.line, lineWidth: 0.8).frame(width: 5, height: 5).padding(.top, 5)
                    Text(change.content ?? "一瞬间").font(serif(16))
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
