import SwiftUI

struct SettingsView: View {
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

