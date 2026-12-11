import Foundation
import Observation

/// Owns the player's progress and writes it to a local JSON file in Application Support.
/// Nothing here touches the network; the file survives app restarts, reboots and updates.
@MainActor
@Observable
final class ProgressStore {
    private(set) var progress: PlayerProgress
    /// Achievements unlocked since the UI last asked, so it can celebrate them.
    private(set) var pendingAchievements: [Achievement] = []

    @ObservationIgnored private let fileURL: URL?
    @ObservationIgnored private let totalLevels: Int

    /// - Parameter fileURL: where to persist; `nil` keeps everything in memory (tests, previews).
    init(fileURL: URL? = ProgressStore.defaultFileURL(), totalLevels: Int = 100) {
        self.fileURL = fileURL
        self.totalLevels = totalLevels
        self.progress = Self.load(from: fileURL) ?? PlayerProgress()
    }

    nonisolated static func defaultFileURL() -> URL? {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        return base.appendingPathComponent("ScrewWordQuest", isDirectory: true)
            .appendingPathComponent("progress.json")
    }

    private static func load(from url: URL?) -> PlayerProgress? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(PlayerProgress.self, from: data)
    }

    private func save() {
        guard let fileURL else { return }
        do {
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(progress)
            try data.write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            // Progress stays in memory; the next successful save will catch up.
            #if DEBUG
            print("ProgressStore save failed: \(error)")
            #endif
        }
    }

    // MARK: - Queries

    var coins: Int { progress.coins }
    var settings: GameSettings { progress.settings }
    func stars(for level: Int) -> Int { progress.stars[level] ?? 0 }
    func isUnlocked(_ level: Int) -> Bool { progress.isUnlocked(level, totalLevels: totalLevels) }
    var nextLevel: Int { progress.nextLevel(totalLevels: totalLevels) }

    // MARK: - Coins

    func canAfford(_ cost: Int) -> Bool { progress.coins >= cost }

    /// Spends coins if the balance allows it. Returns false (and spends nothing) otherwise.
    @discardableResult
    func spend(_ cost: Int) -> Bool {
        guard cost >= 0, progress.coins >= cost else { return false }
        progress.coins -= cost
        progress.statistics.coinsSpent += cost
        save()
        return true
    }

    func earn(_ amount: Int) {
        guard amount > 0 else { return }
        progress.coins += amount
        progress.statistics.coinsEarned += amount
        save()
    }

    // MARK: - Gameplay records

    func recordLevelStarted(_ level: Int) {
        progress.statistics.levelsStarted += 1
        progress.lastPlayedLevel = level
        save()
    }

    func recordLevelFailed() {
        progress.statistics.levelsFailed += 1
        save()
    }

    func recordWordFound(letters: Int) {
        progress.statistics.totalWords += 1
        progress.statistics.screwsRemoved += letters
        evaluateAchievements()
        save()
    }

    func recordBonusWord() {
        progress.statistics.bonusWords += 1
        evaluateAchievements()
        save()
    }

    func recordHintUsed() {
        progress.statistics.hintsUsed += 1
        save()
    }

    func addPlayTime(_ seconds: Double) {
        guard seconds > 0, seconds < 6 * 3600 else { return }
        progress.statistics.playSeconds += seconds
        save()
    }

    /// Stores the result of a completed level and pays out its coins.
    func recordLevelCompleted(_ result: LevelResult) {
        let previous = progress.stars[result.levelID] ?? 0
        progress.stars[result.levelID] = max(previous, result.stars)
        if result.stars == 3 && previous < 3 { progress.statistics.perfectLevels += 1 }
        let best = progress.statistics.bestScores[result.levelID] ?? 0
        progress.statistics.bestScores[result.levelID] = max(best, result.score)
        progress.coins += result.totalCoins
        progress.statistics.coinsEarned += result.totalCoins
        evaluateAchievements()
        save()
    }

    // MARK: - Achievements

    private func evaluateAchievements() {
        for achievement in Achievement.allCases where !progress.achievements.contains(achievement.id) {
            if achievement.isMet(by: progress) {
                progress.achievements.insert(achievement.id)
                progress.coins += achievement.reward
                progress.statistics.coinsEarned += achievement.reward
                pendingAchievements.append(achievement)
            }
        }
    }

    func takePendingAchievements() -> [Achievement] {
        defer { pendingAchievements.removeAll() }
        return pendingAchievements
    }

    // MARK: - Settings

    func updateSettings(_ change: (inout GameSettings) -> Void) {
        change(&progress.settings)
        save()
    }

    func markTutorialSeen() {
        guard !progress.tutorialSeen else { return }
        progress.tutorialSeen = true
        save()
    }

    /// Wipes progress but keeps the player's audio/haptic preferences.
    func resetProgress() {
        let settings = progress.settings
        progress = PlayerProgress()
        progress.settings = settings
        progress.tutorialSeen = true
        pendingAchievements.removeAll()
        save()
    }

    #if DEBUG
    /// Screenshot mode only: swaps in a prepared progress snapshot.
    func debugReplace(with demo: PlayerProgress) {
        progress = demo
        pendingAchievements.removeAll()
        save()
    }
    #endif
}
