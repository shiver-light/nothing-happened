import SwiftUI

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

