import SwiftUI

@main struct NothingHappenedApp: App {
    @StateObject private var store = EventStore()
    var body: some Scene {
        WindowGroup { RootView().environmentObject(store) }
    }
}

