import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var store: EventStore
    @Binding var lockEnabled: Bool
    var authenticate: (@escaping (Bool) -> Void) -> Void
    var erased: () -> Void
    var back: () -> Void
    @State private var showExport = false
    @State private var showDay = false
    @State private var showImport = false
    @State private var showErase = false
    @State private var showPrivacyNote = false
    @State private var shareURL: URL?
    @State private var preview: EventStore.ImportPreview?
    @State private var selectedDay = Date()
    private var version: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "" }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Button("‹ 返回", action: back).font(serif(14))
                Text("设置").font(serif(28)).padding(.top, 35)
                Text("Settings.").font(serif(15)).italic().foregroundStyle(Palette.muted).padding(.top, 8)
                action("上锁", "Lock", symbol: lockEnabled ? "⊙" : "○") {
                    authenticate { if $0 { lockEnabled.toggle() } }
                }.padding(.top, 65)
                action("带走", "Take Away", symbol: "↗") { showExport = true }.padding(.top, 45)
                action("带回", "Bring Back", symbol: "↙") { showImport = true }.padding(.top, 18)
                action("抹去一切", "Erase Everything", symbol: "", color: Color(red: 150/255, green: 111/255, blue: 103/255)) {
                    showErase = true
                }.padding(.top, 90)
                Spacer(minLength: 90)
                Text("这里发生的一切，只属于你。\n\nEverything that happens here belongs to you.")
                    .font(serif(13)).foregroundStyle(Palette.muted)
                Text("无事发生 · \(version)").font(serif(12)).foregroundStyle(Palette.faint).padding(.top, 32)
            }.padding(30)
        }.paper()
        .confirmationDialog("带走", isPresented: $showExport) {
            Button("某一天") { showDay = true }
            Button("全部") { prepareShare { try store.backup() } }
        }
        .sheet(isPresented: $showDay) {
            VStack(spacing: 25) {
                Text("带走这一天").font(serif(24))
                DatePicker("日期", selection: $selectedDay, displayedComponents: .date).datePickerStyle(.graphical)
                Text("这一天，有 \(EventDayProjection.events(store.events, on: selectedDay).count) 件事情发生。")
                    .font(serif(14)).foregroundStyle(Palette.muted)
                Button("带走这一天 ↗") { prepareShare { try store.dayText(selectedDay) }; showDay = false }
                    .disabled(EventDayProjection.events(store.events, on: selectedDay).isEmpty)
                Button("取消") { showDay = false }
            }.padding(30).paper()
        }
        .sheet(item: $shareURL) { url in
            VStack(spacing: 22) {
                Text("文件包含私人记录，请妥善保管。").font(serif(14)).foregroundStyle(Palette.muted)
                ShareLink(item: url) { Text("分享文件 ↗").font(serif(17)) }
                Button("返回") { shareURL = nil }
            }.padding(30).presentationDetents([.medium]).paper()
        }
        .fileImporter(isPresented: $showImport, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                preview = try store.previewImport(Data(contentsOf: url))
            } catch { store.errorMessage = "无法读取这份记录。请选择 JSON 备份。" }
        }
        .alert("带回", isPresented: Binding(get: { preview != nil }, set: { if !$0 { preview = nil } })) {
            Button("取消", role: .cancel) { preview = nil }
            Button("带回其余记录") { if let preview { _ = store.importEvents(preview) }; preview = nil }
        } message: {
            if let preview { Text("共 \(preview.incoming.count) 件；新增 \(preview.additions.count) 件；重复 \(preview.duplicates) 件；冲突 \(preview.conflicts) 件。冲突保留本机版本。") }
        }
        .fullScreenCover(isPresented: $showErase) {
            EraseEverythingView(lockEnabled: lockEnabled, authenticate: authenticate, backup: { try? store.backup() }, erase: {
                if store.eraseEverything() { showErase = false; erased() }
            }, cancel: { showErase = false })
        }
    }
    private func action(_ title: String, _ subtitle: String, symbol: String, color: Color = Palette.ink,
                        perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text(title).font(serif(17))
                    Text(subtitle).font(serif(12)).italic().foregroundStyle(Palette.muted)
                }
                Spacer()
                Text(symbol).font(serif(19))
            }.frame(minHeight: 48).contentShape(Rectangle())
        }.buttonStyle(.plain).foregroundStyle(color)
    }
    private func prepareShare(_ make: () throws -> URL) {
        do { shareURL = try make() } catch { store.errorMessage = "文件暂时无法生成。请重试。" }
    }
}

private struct EraseEverythingView: View {
    @Environment(\.scenePhase) private var scenePhase
    var lockEnabled: Bool
    var authenticate: (@escaping (Bool) -> Void) -> Void
    var backup: () -> URL?
    var erase: () -> Void
    var cancel: () -> Void
    @State private var shareURL: URL?
    @State private var holding = false
    @State private var progress = 0.0
    var body: some View {
        VStack(spacing: 25) {
            Spacer()
            Circle().stroke(Palette.line.opacity(1 - progress), lineWidth: 0.9).frame(width: 98, height: 98)
            Text("仿佛什么也没有发生。").font(serif(23))
            Text("As if nothing ever happened.").font(serif(14)).italic().foregroundStyle(Palette.muted)
            Text("所有正在发生的事，\n所有已经结束的事，\n以及留下的每一次变化，\n都将被永久删除。\n\n此操作无法撤销。")
                .font(serif(15)).multilineTextAlignment(.center).lineSpacing(8).padding(.top, 30)
            Spacer()
            Button("先带走一份备份") { shareURL = backup() }.font(serif(15))
            Text("长按 3 秒，永久删除").font(serif(15)).frame(maxWidth: .infinity, minHeight: 55)
                .contentShape(Rectangle())
                .onLongPressGesture(minimumDuration: 3, pressing: { pressing in
                    holding = pressing
                    withAnimation(.linear(duration: pressing ? 3 : 0.4)) { progress = pressing ? 1 : 0 }
                }, perform: {
                    if lockEnabled { authenticate { if $0 { erase() } else { progress = 0 } } }
                    else { erase() }
                })
            Button("取消", action: cancel).font(serif(15)).padding(.bottom, 30)
        }.padding(30).frame(maxWidth: .infinity, maxHeight: .infinity).paper()
        .onChange(of: scenePhase) { _, phase in if phase != .active { holding = false; progress = 0 } }
        .sheet(item: $shareURL) { url in
            VStack(spacing: 20) {
                Text("文件包含私人记录，请妥善保管。").font(serif(14)).foregroundStyle(Palette.muted)
                ShareLink(item: url) { Text("分享文件 ↗") }
                Button("返回") { shareURL = nil }
            }.padding(30).presentationDetents([.medium]).paper()
        }
    }
}

extension URL: @retroactive Identifiable { public var id: String { absoluteString } }
