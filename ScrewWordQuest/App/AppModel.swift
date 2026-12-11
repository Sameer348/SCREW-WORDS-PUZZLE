import Foundation
import Observation
import SwiftUI

/// Screens of the app. Navigation is a simple state machine so transitions stay game-like.
enum Route: Equatable {
    case splash
    case home
    case levels
    case game(Int)
    case settings
    case statistics
    case tutorial
}

/// Shared app services: bundled content, saved progress and navigation.
@MainActor
@Observable
final class AppModel {
    private(set) var route: Route = .splash
    private(set) var levels = LevelRepository(levels: [])
    private(set) var dictionary: any WordValidating = TargetOnlyDictionary(words: [])
    private(set) var isLoaded = false
    private(set) var loadError: String?
    /// Where the Settings/Statistics/Tutorial screens return to.
    private(set) var returnRoute: Route = .home

    let store: ProgressStore

    init(store: ProgressStore = ProgressStore()) {
        self.store = store
        #if DEBUG
        if ScreenshotMode.useDemoProgress { store.debugReplace(with: .screenshotDemo) }
        #endif
    }

    /// Loads levels and the dictionary off the main thread, then applies saved settings.
    func load() async {
        guard !isLoaded else { return }
        let loaded = await Task.detached(priority: .userInitiated) { () -> Result<(LevelRepository, WordDictionary), Error> in
            do {
                return .success((try LevelRepository.loadBundled(), try WordDictionary.loadBundled()))
            } catch {
                return .failure(error)
            }
        }.value
        switch loaded {
        case .success(let (repo, dict)):
            levels = repo
            dictionary = dict
            isLoaded = true
            applySettings()
            await AudioManager.shared.prepare()
        case .failure(let error):
            loadError = "Game data could not be loaded (\(error)). Please reinstall the app."
        }
    }

    func applySettings() {
        AudioManager.shared.apply(store.settings)
        HapticsManager.shared.apply(store.settings)
    }

    // MARK: - Navigation

    func go(_ route: Route) {
        if case .settings = route { returnRoute = currentBaseRoute }
        if case .statistics = route { returnRoute = currentBaseRoute }
        if case .tutorial = route { returnRoute = currentBaseRoute }
        withAnimation(.easeInOut(duration: 0.35)) { self.route = route }
    }

    func goBack() {
        go(returnRoute)
    }

    func play(level: Int) {
        guard levels.level(level) != nil, store.isUnlocked(level) else { return }
        go(.game(level))
    }

    /// Leaves the splash: first-time players see the tutorial.
    func finishSplash() {
        guard isLoaded else { return }
        #if DEBUG
        if let target = ScreenshotMode.route {
            returnRoute = .home
            withAnimation(.easeInOut(duration: 0.35)) { route = target }
            return
        }
        #endif
        if store.progress.tutorialSeen {
            go(.home)
        } else {
            returnRoute = .home
            withAnimation(.easeInOut(duration: 0.35)) { route = .tutorial }
        }
    }

    private var currentBaseRoute: Route {
        switch route {
        case .settings, .statistics, .tutorial, .splash: returnRoute
        default: route
        }
    }
}
