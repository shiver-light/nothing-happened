import SwiftUI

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

