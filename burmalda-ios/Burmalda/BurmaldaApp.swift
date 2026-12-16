import SwiftUI

@main
struct BurmaldaApp: App {
    @StateObject private var store = SoundStore()
    @StateObject private var player = SoundPlayer()
    @StateObject private var themeManager = ThemeManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(player)
                .environmentObject(themeManager)
                .environment(\.appTheme, themeManager.theme)
                .tint(themeManager.theme.accent)
        }
    }
}
