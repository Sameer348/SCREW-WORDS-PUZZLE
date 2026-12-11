import Foundation
import Testing
@testable import ScrewWordQuest

@Suite("Scoring, economy and saved progress")
@MainActor
struct ProgressTests {
    private func tempURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("swq-tests-\(UUID().uuidString)")
            .appendingPathComponent("progress.json")
    }

    @Test func starsDependOnHintsAndMistakes() {
        #expect(ScoreCalculator.stars(hintsUsed: 0, mistakes: 0) == 3)
        #expect(ScoreCalculator.stars(hintsUsed: 1, mistakes: 1) == 2)
        #expect(ScoreCalculator.stars(hintsUsed: 2, mistakes: 3) == 1)
    }

    @Test func firstClearPaysFullRewardReplayPaysHalf() {
        var engine = PuzzleEngine(level: Fixtures.catDog(), dictionary: Fixtures.dictionary)
        do { let result = engine.solveInOrder(); #expect(result) }
        let first = ScoreCalculator.result(for: engine, previousStars: 0)
        #expect(first.stars == 3)
        #expect(first.baseCoins == 10)
        #expect(first.starCoins == 3 * Economy.coinsPerStar)
        #expect(first.flawlessBonus == Economy.flawlessBonus)
        #expect(first.score > 0)

        let replay = ScoreCalculator.result(for: engine, previousStars: 3)
        #expect(replay.baseCoins == 5)
        #expect(replay.starCoins == 0)
        #expect(replay.flawlessBonus == 0)
    }

    @Test func coinsCanOnlyBeSpentWhenAffordable() {
        let store = ProgressStore(fileURL: nil)
        #expect(store.coins == Economy.startingCoins)
        #expect(store.spend(Economy.hintCost))
        #expect(store.coins == Economy.startingCoins - Economy.hintCost)
        #expect(!store.spend(10_000))
        #expect(store.coins == Economy.startingCoins - Economy.hintCost)
        store.earn(5)
        #expect(store.coins == Economy.startingCoins - Economy.hintCost + 5)
    }

    @Test func levelsUnlockInOrder() {
        let store = ProgressStore(fileURL: nil)
        #expect(store.isUnlocked(1))
        #expect(!store.isUnlocked(2))
        #expect(store.nextLevel == 1)
        store.recordLevelCompleted(result(level: 1, stars: 2))
        #expect(store.isUnlocked(2))
        #expect(!store.isUnlocked(3))
        #expect(store.nextLevel == 2)
        #expect(store.stars(for: 1) == 2)
        store.recordLevelCompleted(result(level: 1, stars: 1))
        #expect(store.stars(for: 1) == 2, "best star rating is kept")
    }

    @Test func completingLevelAwardsCoinsAndAchievement() {
        let store = ProgressStore(fileURL: nil)
        let r = result(level: 1, stars: 3)
        store.recordLevelCompleted(r)
        let expected = Economy.startingCoins + r.totalCoins + Achievement.firstTwist.reward
        #expect(store.coins == expected)
        #expect(store.progress.achievements.contains(Achievement.firstTwist.id))
        #expect(store.takePendingAchievements() == [.firstTwist])
        #expect(store.takePendingAchievements().isEmpty)
    }

    @Test func progressPersistsAcrossLaunches() {
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        do {
            let store = ProgressStore(fileURL: url)
            store.recordLevelCompleted(result(level: 1, stars: 3))
            store.recordWordFound(letters: 4)
            store.updateSettings { $0.musicEnabled = false; $0.hapticsEnabled = false }
            store.markTutorialSeen()
        }
        let reloaded = ProgressStore(fileURL: url)
        #expect(reloaded.stars(for: 1) == 3)
        #expect(reloaded.progress.statistics.totalWords == 1)
        #expect(reloaded.settings.musicEnabled == false)
        #expect(reloaded.settings.hapticsEnabled == false)
        #expect(reloaded.settings.soundEnabled == true)
        #expect(reloaded.progress.tutorialSeen)
        #expect(reloaded.isUnlocked(2))
    }

    @Test func resetClearsProgressButKeepsPreferences() {
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        let store = ProgressStore(fileURL: url)
        store.recordLevelCompleted(result(level: 1, stars: 3))
        store.updateSettings { $0.soundEnabled = false }
        store.resetProgress()
        #expect(store.progress.completedLevels == 0)
        #expect(store.coins == Economy.startingCoins)
        #expect(store.settings.soundEnabled == false)
        #expect(ProgressStore(fileURL: url).progress.completedLevels == 0)
    }

    @Test func corruptSaveFallsBackToFreshProgress() throws {
        let url = tempURL()
        defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: url)
        let store = ProgressStore(fileURL: url)
        #expect(store.coins == Economy.startingCoins)
    }

    @Test func viewModelChargesForHintsAndTracksProgress() {
        let store = ProgressStore(fileURL: nil)
        let model = GameViewModel(levelID: 1, levels: Fixtures.levels, dictionary: Fixtures.words, store: store)
        model.start()
        let before = store.coins
        model.hint()
        #expect(store.coins == before - Economy.hintCost)
        #expect(model.engine.hintsUsed == 1)
        #expect(model.undoCost == 0)
        #expect(model.shuffleCost == 0)
        #expect(store.progress.statistics.levelsStarted == 1)
    }

    private func result(level: Int, stars: Int) -> LevelResult {
        LevelResult(levelID: level, stars: stars, score: 100, baseCoins: 10, starCoins: stars * 5,
                    flawlessBonus: stars == 3 ? 10 : 0, bonusWordCoins: 0, isFirstClear: true)
    }
}
