import SwiftUI

@main
struct BurmaldaApp: App {
    @StateObject private var store = SoundStore()
    @StateObject private var player = SoundPlayer()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(player)
        }
    }
}
