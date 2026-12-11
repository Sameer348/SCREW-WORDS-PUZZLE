import SwiftUI

@main
struct ScrewWordQuestApp: App {
    @State private var app = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .preferredColorScheme(.dark)
                .statusBarHidden(false)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active: AudioManager.shared.resume()
            case .background, .inactive: AudioManager.shared.suspend()
            @unknown default: break
            }
        }
    }
}

/// Switches between screens with game-style transitions.
struct RootView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        ZStack {
            Palette.night.ignoresSafeArea()
            switch app.route {
            case .splash:
                SplashView()
                    .transition(.opacity)
            case .home:
                HomeView()
                    .transition(.opacity)
            case .levels:
                LevelSelectView()
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            case .game(let id):
                GameView(model: GameViewModel(levelID: id, levels: app.levels, dictionary: app.dictionary, store: app.store))
                    .id(id)
                    .transition(.opacity.combined(with: .scale(scale: 1.05)))
            case .settings:
                SettingsView()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            case .statistics:
                StatisticsView()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            case .tutorial:
                TutorialView()
                    .transition(.opacity)
            }
        }
    }
}
