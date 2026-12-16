import SwiftUI

struct RootView: View {
    @EnvironmentObject private var store: SoundStore
    @EnvironmentObject private var player: SoundPlayer
    @EnvironmentObject private var themeManager: ThemeManager
    @Environment(\.scenePhase) private var scenePhase

    @State private var showSettings = false

    var body: some View {
        ZStack {
            AuroraBackgroundView()
                .ignoresSafeArea()

            HomeView(showSettings: $showSettings)
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    bottomBar
                }
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(store)
                .environmentObject(player)
                .environmentObject(themeManager)
                .environment(\.appTheme, themeManager.theme)
        }
        .overlay(alignment: .top) {
            if let message = store.toastMessage {
                ToastView(text: message)
                    .padding(.top, 8)
                    .padding(.horizontal, 20)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(20)
            }
        }
        .animation(.spring(response: 0.5, dampingFraction: 0.86), value: player.currentSound?.id)
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: store.toastMessage)
        .task {
            store.handleForeground()
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                store.handleForeground()
            }
        }
    }

    @ViewBuilder
    private var bottomBar: some View {
        if let sound = player.currentSound {
            PlayerBar(sound: sound)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 6)
                .background(
                    LinearGradient(
                        colors: [Color.clear, Theme.ink.opacity(0.62)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .ignoresSafeArea(edges: .bottom)
                    .allowsHitTesting(false)
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }
}
