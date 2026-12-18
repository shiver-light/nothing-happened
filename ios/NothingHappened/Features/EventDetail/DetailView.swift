import SwiftUI

struct DetailView: View {
    @EnvironmentObject private var store: EventStore
    @State private var shareURL: URL?
    var event: LifeEvent
    var back: () -> Void
    var edit: () -> Void
    var deleted: () -> Void
    @State private var confirmDelete = false
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack { Button("‹ 返回", action: back); Spacer(); Button("↗") { do { shareURL = try store.backup([event]) } catch { store.errorMessage = "文件暂时无法生成。" } }.accessibilityLabel("分享这一件事"); Button("编辑", action: edit) }.font(serif(14))
            Group {
                if event.timePrecision == .unknown { Text("发生时间不确定") }
                else { Text(event.displayDate, format: .dateTime.year().month().day()) }
            }.font(serif(13)).foregroundStyle(Palette.muted)
            HStack { Spacer(); OrganicCircle(seeds: [event.visualSeed], changes: event.changes.count); Spacer() }
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    if let initial = event.initialState { section("起初", initial) }
                    if let description = event.description { section("发生了什么", description) }
                    TimelineContentForDetail(event: event)
                    if let final = event.finalState { section("最后", final) }
                    Text(event.status == .unchanged ? "一切都和之前一样。" : event.status == .changed ? "有些不同了。" : "仍在发生。")
                        .font(serif(16)).padding(.top, 15)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            Button("删除这件事", role: .destructive) { confirmDelete = true }.font(serif(13)).frame(maxWidth: .infinity)
        }.padding(30).paper()
            .sheet(item: $shareURL) { url in
                VStack(spacing: 20) {
                    Text("文件包含私人记录，请妥善保管。").font(serif(14)).foregroundStyle(Palette.muted)
                    ShareLink(item: url) { Text("分享文件 ↗") }
                    Button("返回") { shareURL = nil }
                }.padding(30).presentationDetents([.medium]).paper()
            }
            .confirmationDialog("删除这件事？", isPresented: $confirmDelete) {
                Button("删除", role: .destructive, action: deleted)
            } message: { Text("此操作无法撤销。") }
    }
    func section(_ title: String, _ content: String) -> some View {
        VStack(alignment: .leading, spacing: 10) { Text(title).font(serif(12)).foregroundStyle(Palette.muted); Text(content).font(serif(17)) }
    }
}

