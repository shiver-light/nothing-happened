import SwiftUI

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

