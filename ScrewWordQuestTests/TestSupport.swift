import Foundation
@testable import ScrewWordQuest

/// Small dictionary for engine tests.
struct StubDictionary: WordValidating {
    let words: Set<String>
    init(_ words: [String]) { self.words = Set(words.map { $0.lowercased() }) }
    func contains(_ word: String) -> Bool { words.contains(word.lowercased()) }
}

enum Fixtures {
    /// CAT (free) + DOG (locked behind one word), with a tight "O".
    static func catDog(moveLimit: Int? = nil) -> LevelData {
        LevelData(
            id: 999, difficulty: .beginner, words: ["CAT", "DOG"], columns: 3, rows: 2,
            screws: [
                ScrewData(id: 0, letter: "C", x: 0.1, y: 0.2, lock: 0, turns: 1, plank: 0, color: 0),
                ScrewData(id: 1, letter: "A", x: 0.5, y: 0.2, lock: 0, turns: 1, plank: 0, color: 1),
                ScrewData(id: 2, letter: "T", x: 0.9, y: 0.2, lock: 0, turns: 1, plank: 0, color: 2),
                ScrewData(id: 3, letter: "D", x: 0.1, y: 0.7, lock: 1, turns: 1, plank: 1, color: 3),
                ScrewData(id: 4, letter: "O", x: 0.5, y: 0.7, lock: 1, turns: 2, plank: 1, color: 4),
                ScrewData(id: 5, letter: "G", x: 0.9, y: 0.7, lock: 1, turns: 1, plank: 1, color: 5),
            ],
            planks: [
                PlankData(id: 0, x: 0, y: 0, w: 1, h: 0.5, angle: 0, style: 0),
                PlankData(id: 1, x: 0, y: 0.5, w: 1, h: 0.5, angle: 0, style: 1),
            ],
            moveLimit: moveLimit, reward: LevelReward(coins: 10))
    }

    static let dictionary = StubDictionary(["cat", "dog", "act", "god", "tag", "cod", "cot"])

    /// Bundled content, loaded once for the whole test run.
    static let levels: LevelRepository = {
        do { return try LevelRepository.loadBundled() } catch { fatalError("levels.json failed to load: \(error)") }
    }()

    static let words: WordDictionary = {
        do { return try WordDictionary.loadBundled() } catch { fatalError("words.txt failed to load: \(error)") }
    }()
}

extension PuzzleEngine {
    /// Taps a screw until it leaves the board (handles tight screws).
    @discardableResult
    mutating func pull(_ id: Int) -> TapOutcome {
        var outcome = tap(screwID: id)
        while case .loosened = outcome { outcome = tap(screwID: id) }
        return outcome
    }

    /// Plays the level the intended way: each target word in order, using any reachable screw.
    mutating func solveInOrder() -> Bool {
        for word in level.words {
            for ch in word {
                guard let screw = screws.first(where: { $0.letter == String(ch) && isAccessible($0) }) else { return false }
                pull(screw.id)
            }
        }
        return isComplete
    }
}
