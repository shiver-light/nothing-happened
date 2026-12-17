import SwiftUI

@main struct NothingHappenedApp: App {
    @StateObject private var store = EventStore()
    var body: some Scene {
        WindowGroup { RootView().environmentObject(store) }
    }
}

enum Palette {
    static let background = Color(red: 243/255, green: 241/255, blue: 235/255)
    static let secondary = Color(red: 235/255, green: 232/255, blue: 224/255)
    static let ink = Color(red: 48/255, green: 49/255, blue: 46/255)
    static let muted = Color(red: 119/255, green: 118/255, blue: 110/255)
    static let faint = Color(red: 165/255, green: 163/255, blue: 155/255)
    static let line = Color(red: 85/255, green: 86/255, blue: 79/255)
    static let divider = Color(red: 220/255, green: 216/255, blue: 206/255)
}

extension View {
    func paper() -> some View { background(Palette.background).foregroundStyle(Palette.ink) }
}

func serif(_ size: CGFloat) -> Font { .system(size: size, design: .serif) }
