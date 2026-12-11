import Foundation

/// Outcome of a finished level: stars, score and the coin breakdown.
struct LevelResult: Equatable, Sendable {
    let levelID: Int
    let stars: Int
    let score: Int
    let baseCoins: Int
    let starCoins: Int
    let flawlessBonus: Int
    let bonusWordCoins: Int
    let isFirstClear: Bool

    var totalCoins: Int { baseCoins + starCoins + flawlessBonus + bonusWordCoins }
}

/// The in-game economy. All costs and rewards live here so they can be balanced in one place.
enum Economy {
    static let startingCoins = 150
    static let hintCost = 20
    static let undoCost = 5
    static let freeUndosPerLevel = 3
    static let shuffleCost = 5
    static let freeShufflesPerLevel = 1
    static let extraMovesCost = 30
    static let extraMovesAmount = 5
    static let coinsPerBonusWord = 2
    static let coinsPerStar = 5
    static let flawlessBonus = 10
}

enum ScoreCalculator {
    /// 3 stars: no hints and no wrong guesses. 2 stars: up to three slips. Otherwise 1.
    static func stars(hintsUsed: Int, mistakes: Int) -> Int {
        let slips = hintsUsed + mistakes
        if slips == 0 { return 3 }
        if slips <= 3 { return 2 }
        return 1
    }

    static func score(for engine: PuzzleEngine) -> Int {
        let letters = engine.foundWords.reduce(0) { $0 + $1.count } * 10
        let bonus = engine.bonusWords.count * 15
        let moves = (engine.movesLeft ?? 0) * 5
        let penalty = (engine.hintsUsed * 10) + (engine.mistakes * 5)
        return max(0, letters + bonus + moves - penalty)
    }

    /// Builds the result for a completed level. Replays pay half the base reward so progress
    /// always matters, but nothing is ever locked behind coins.
    static func result(for engine: PuzzleEngine, previousStars: Int) -> LevelResult {
        let stars = Self.stars(hintsUsed: engine.hintsUsed, mistakes: engine.mistakes)
        let firstClear = previousStars == 0
        let base = firstClear ? engine.level.reward.coins : engine.level.reward.coins / 2
        let newStars = max(0, stars - previousStars)
        return LevelResult(
            levelID: engine.level.id,
            stars: stars,
            score: score(for: engine),
            baseCoins: base,
            starCoins: newStars * Economy.coinsPerStar,
            flawlessBonus: (stars == 3 && previousStars < 3) ? Economy.flawlessBonus : 0,
            bonusWordCoins: engine.bonusWords.count * Economy.coinsPerBonusWord,
            isFirstClear: firstClear
        )
    }
}
