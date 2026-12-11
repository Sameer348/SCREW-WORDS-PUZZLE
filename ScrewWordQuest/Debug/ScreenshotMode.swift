#if DEBUG
import Foundation

/// App Store screenshot helpers, compiled into Debug builds only.
/// Launch arguments: `-SWQDemo YES` loads sample progress, `-SWQScreen levels|stats|settings|tutorial|game:N`
/// opens a screen straight after the splash.
enum ScreenshotMode {
    static var useDemoProgress: Bool { UserDefaults.standard.bool(forKey: "SWQDemo") }

    static var route: Route? {
        guard let value = UserDefaults.standard.string(forKey: "SWQScreen") else { return nil }
        switch value {
        case "home": return .home
        case "levels": return .levels
        case "stats": return .statistics
        case "settings": return .settings
        case "tutorial": return .tutorial
        default:
            if value.hasPrefix("game:"), let id = Int(value.dropFirst(5)) { return .game(id) }
            return nil
        }
    }
}

extension PlayerProgress {
    /// A believable mid-game save: 23 levels done, some coins and achievements.
    static var screenshotDemo: PlayerProgress {
        var p = PlayerProgress()
        p.coins = 1_240
        let pattern = [3, 3, 2, 3, 3, 1, 3, 2, 3, 3, 3, 2]
        for level in 1...23 { p.stars[level] = pattern[(level - 1) % pattern.count] }
        p.tutorialSeen = true
        p.lastPlayedLevel = 24
        p.achievements = ["firstTwist", "apprentice", "wordsmith", "starCollector", "perfectionist"]
        var s = GameStatistics()
        s.totalWords = 96
        s.bonusWords = 14
        s.hintsUsed = 7
        s.levelsStarted = 27
        s.levelsFailed = 4
        s.coinsEarned = 1_390
        s.coinsSpent = 300
        s.perfectLevels = 15
        s.screwsRemoved = 412
        for level in 1...23 { s.bestScores[level] = 180 + level * 37 }
        s.playSeconds = 2 * 3600 + 14 * 60
        p.statistics = s
        return p
    }
}
#endif
