import Foundation

/// Player-controlled preferences. Stored only on the device.
struct GameSettings: Codable, Sendable, Equatable {
    var soundEnabled = true
    var musicEnabled = true
    var vibrationEnabled = true
    var hapticsEnabled = true
}

/// Lifetime statistics shown on the Statistics screen.
struct GameStatistics: Codable, Sendable, Equatable {
    var totalWords = 0
    var bonusWords = 0
    var hintsUsed = 0
    var levelsStarted = 0
    var levelsFailed = 0
    var coinsEarned = 0
    var coinsSpent = 0
    var perfectLevels = 0
    var screwsRemoved = 0
    var bestScores: [Int: Int] = [:]
    var playSeconds: Double = 0
}

/// Everything the game remembers between launches. Saved as local JSON; never uploaded.
struct PlayerProgress: Codable, Sendable, Equatable {
    static let currentVersion = 1

    var version = PlayerProgress.currentVersion
    var coins = Economy.startingCoins
    /// Best star rating per level id (1...3). Missing = never completed.
    var stars: [Int: Int] = [:]
    var settings = GameSettings()
    var statistics = GameStatistics()
    var achievements: Set<String> = []
    var tutorialSeen = false
    var lastPlayedLevel = 1

    var completedLevels: Int { stars.count }
    var totalStars: Int { stars.values.reduce(0, +) }
    var threeStarLevels: Int { stars.values.filter { $0 >= 3 }.count }
    var totalScore: Int { statistics.bestScores.values.reduce(0, +) }

    /// The furthest level the player may open (levels unlock one after another).
    func highestUnlocked(totalLevels: Int) -> Int {
        var next = 1
        while stars[next] != nil && next < totalLevels { next += 1 }
        return next
    }

    func isUnlocked(_ level: Int, totalLevels: Int) -> Bool {
        level >= 1 && level <= highestUnlocked(totalLevels: totalLevels) || stars[level] != nil
    }

    /// Level the Play button should open: the first uncompleted level.
    func nextLevel(totalLevels: Int) -> Int {
        highestUnlocked(totalLevels: totalLevels)
    }
}
