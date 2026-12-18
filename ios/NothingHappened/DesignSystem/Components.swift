import SwiftUI

struct FormPage<Content: View>: View {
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

struct Field: View {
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

struct PrimaryButton: View {
    var title: String
    var action: () -> Void
    init(_ title: String, action: @escaping () -> Void) { self.title = title; self.action = action }
    var body: some View { Button(action: action) { Text(title).font(serif(17)).frame(maxWidth: .infinity).padding(17).overlay(Rectangle().stroke(Palette.line, lineWidth: 0.8)) }.buttonStyle(.plain) }
}

struct Choice: View {
    var title: String; var subtitle: String; var action: () -> Void
    init(_ title: String, _ subtitle: String, action: @escaping () -> Void) { self.title = title; self.subtitle = subtitle; self.action = action }
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) { Text(title).font(serif(18)); Text(subtitle).font(serif(13)).italic().foregroundStyle(Palette.muted); Rectangle().fill(Palette.divider).frame(height: 1).padding(.top, 13) }
        }.buttonStyle(.plain)
    }
}

struct BackButton: View {
    var action: () -> Void
    var body: some View { Button("‹ 返回", action: action).font(serif(14)) }
}

