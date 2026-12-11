import Testing
@testable import ScrewWordQuest

@Suite("Puzzle engine")
struct PuzzleEngineTests {
    private func makeEngine(moveLimit: Int? = nil) -> PuzzleEngine {
        PuzzleEngine(level: Fixtures.catDog(moveLimit: moveLimit), dictionary: Fixtures.dictionary)
    }

    @Test func boardInitialisesFromLevelData() {
        let engine = makeEngine()
        #expect(engine.screws.count == 6)
        #expect(engine.screws.allSatisfy { $0.status == .seated })
        #expect(engine.tray.isEmpty)
        #expect(engine.remainingWords == ["CAT", "DOG"])
        #expect(!engine.isComplete)
    }

    @Test func tappingFreeScrewMovesLetterToTray() {
        var engine = makeEngine()
        do { let result = engine.tap(screwID: 0); #expect(result == .picked) }
        #expect(engine.tray == [0])
        #expect(engine.trayWord == "C")
        #expect(engine.screw(0)?.status == .inTray)
        #expect(engine.movesUsed == 1)
    }

    @Test func lockedScrewCannotBeSelected() {
        var engine = makeEngine()
        do { let result = engine.tap(screwID: 3); #expect(result == .locked) }
        #expect(engine.tray.isEmpty)
        #expect(engine.movesUsed == 0)
    }

    @Test func screwInTrayCannotBeTappedAgain() {
        var engine = makeEngine()
        engine.tap(screwID: 0)
        do { let result = engine.tap(screwID: 0); #expect(result == .unavailable) }
        do { let result = engine.tap(screwID: 42); #expect(result == .unavailable) }
    }

    @Test func completingWordRemovesScrewsDropsPlankAndUnlocks() {
        var engine = makeEngine()
        engine.tap(screwID: 0)
        engine.tap(screwID: 1)
        do { let result = engine.tap(screwID: 2); #expect(result == .wordCompleted("CAT")) }
        #expect(engine.foundWords == ["CAT"])
        #expect(engine.tray.isEmpty)
        #expect([0, 1, 2].allSatisfy { engine.screw($0)?.status == .removed })
        #expect(engine.droppedPlanks == [0])
        if let d = engine.screw(3) { #expect(engine.isAccessible(d)) }
    }

    @Test func tightScrewNeedsExtraTurns() {
        var engine = makeEngine()
        _ = engine.solveFirstWord()
        do { let result = engine.tap(screwID: 4); #expect(result == .loosened(remaining: 1)) }
        #expect(engine.screw(4)?.status == .seated)
        do { let result = engine.tap(screwID: 4); #expect(result == .picked) }
        #expect(engine.movesUsed == 5)
    }

    @Test func fullLevelCompletes() {
        var engine = makeEngine()
        do { let result = engine.solveInOrder(); #expect(result) }
        #expect(engine.isComplete)
        #expect(engine.droppedPlanks == [0, 1])
        #expect(!engine.canUndo)
    }

    @Test func returningLetterReseatsLoose() {
        var engine = makeEngine()
        engine.tap(screwID: 1)
        engine.returnFromTray(at: 0)
        #expect(engine.tray.isEmpty)
        #expect(engine.screw(1)?.status == .seated)
        #expect(engine.screw(1)?.turnsRemaining == 1)
    }

    @Test func clearTrayReturnsEverything() {
        var engine = makeEngine()
        engine.tap(screwID: 2)
        engine.tap(screwID: 1)
        engine.clearTray()
        #expect(engine.tray.isEmpty)
        #expect([1, 2].allSatisfy { engine.screw($0)?.status == .seated })
    }

    @Test func undoRestoresPreviousStates() {
        var engine = makeEngine()
        engine.tap(screwID: 0)
        engine.tap(screwID: 1)
        do { let result = engine.undo(); #expect(result) }
        #expect(engine.tray == [0])
        #expect(engine.movesUsed == 1)
        #expect(engine.screw(1)?.status == .seated)

        engine.tap(screwID: 1)
        engine.tap(screwID: 2)  // completes CAT
        #expect(engine.foundWords == ["CAT"])
        do { let result = engine.undo(); #expect(result) }
        #expect(engine.foundWords.isEmpty)
        #expect(engine.tray == [0, 1])
        #expect(engine.screw(2)?.status == .seated)
        if let d = engine.screw(3) { #expect(engine.locksRemaining(for: d) == 1) }
    }

    @Test func undoWithNoHistoryDoesNothing() {
        var engine = makeEngine()
        #expect(!engine.canUndo)
        do { let undone = engine.undo(); #expect(!undone) }
    }

    @Test func bonusWordIsRewardedAndLettersReturn() {
        var engine = makeEngine()
        engine.tap(screwID: 1)  // A
        engine.tap(screwID: 0)  // C
        engine.tap(screwID: 2)  // T -> "ACT"
        do { let result = engine.submit(); #expect(result == .bonus("ACT")) }
        #expect(engine.bonusWords == ["ACT"])
        #expect(engine.tray.isEmpty)
        #expect(engine.mistakes == 0)

        engine.tap(screwID: 1); engine.tap(screwID: 0); engine.tap(screwID: 2)
        do { let result = engine.submit(); #expect(result == .alreadyFound("ACT")) }
    }

    @Test func invalidWordCountsAsMistake() {
        var engine = makeEngine()
        engine.tap(screwID: 2)  // T
        engine.tap(screwID: 0)  // C
        engine.tap(screwID: 1)  // A -> "TCA"
        do { let result = engine.submit(); #expect(result == .invalid("TCA")) }
        #expect(engine.mistakes == 1)
        #expect(engine.tray.isEmpty)
    }

    @Test func shortWordsAreRejectedWithoutPenalty() {
        var engine = makeEngine()
        engine.tap(screwID: 0)
        engine.tap(screwID: 1)
        do { let result = engine.submit(); #expect(result == .tooShort) }
        #expect(engine.mistakes == 0)
        #expect(engine.tray.count == 2)
    }

    @Test func hintRevealsNextLetterAndPointsAtScrew() {
        var engine = makeEngine()
        let hint = engine.hint()
        #expect(hint == HintResult(word: "CAT", revealedCount: 1, screwID: 0))
        #expect(engine.revealed["CAT"] == 1)
        #expect(engine.hintsUsed == 1)
        engine.tap(screwID: 0)
        let second = engine.hint()
        #expect(second?.revealedCount == 2)
        #expect(second?.screwID == 1)
    }

    @Test func shufflePreservesReachableLetters() {
        var engine = makeEngine()
        var rng = SeededGenerator(seed: 3)
        let before = engine.screws.filter { engine.isAccessible($0) }.map(\.letter).sorted()
        let lockedBefore = engine.screws.filter { !engine.isAccessible($0) }.map(\.letter)
        do { let result = engine.shuffle(using: &rng); #expect(result) }
        let after = engine.screws.filter { engine.isAccessible($0) }.map(\.letter).sorted()
        #expect(before == after)
        #expect(engine.screws.filter { !engine.isAccessible($0) }.map(\.letter) == lockedBefore)
        do { let result = engine.solveInOrder(); #expect(result) }
    }

    @Test func moveLimitCausesFailure() {
        var engine = makeEngine(moveLimit: 2)
        engine.tap(screwID: 2)
        engine.tap(screwID: 1)
        #expect(engine.movesLeft == 0)
        #expect(engine.isFailed)
        do { let result = engine.tap(screwID: 0); #expect(result == .unavailable) }
        engine.addMoves(5)
        #expect(!engine.isFailed)
        #expect(engine.movesLeft == 5)
    }

    @Test func stuckBoardReleasesAllLocks() {
        // AB is free; AXE's E is locked behind 1 word. Using the "wrong" A for AB strands E.
        let level = LevelData(
            id: 998, difficulty: .easy, words: ["AB", "AXE"], columns: 3, rows: 2,
            screws: [
                ScrewData(id: 0, letter: "A", x: 0.1, y: 0.2, lock: 0, turns: 1, plank: 0, color: 0),
                ScrewData(id: 1, letter: "B", x: 0.5, y: 0.2, lock: 0, turns: 1, plank: 0, color: 0),
                ScrewData(id: 2, letter: "A", x: 0.9, y: 0.2, lock: 0, turns: 1, plank: 0, color: 0),
                ScrewData(id: 3, letter: "X", x: 0.1, y: 0.7, lock: 0, turns: 1, plank: 0, color: 0),
                ScrewData(id: 4, letter: "E", x: 0.5, y: 0.7, lock: 5, turns: 1, plank: 0, color: 0),
            ],
            planks: [PlankData(id: 0, x: 0, y: 0, w: 1, h: 1, angle: 0, style: 0)],
            moveLimit: nil, reward: LevelReward(coins: 1))
        var engine = PuzzleEngine(level: level, dictionary: Fixtures.dictionary)
        engine.tap(screwID: 2)
        engine.tap(screwID: 1)
        #expect(engine.foundWords == ["AB"])
        #expect(engine.locksReleased)
        do { let result = engine.solveRemaining(); #expect(result) }
    }
}

private extension PuzzleEngine {
    mutating func solveFirstWord() -> Bool {
        for ch in level.words[0] {
            guard let screw = screws.first(where: { $0.letter == String(ch) && isAccessible($0) }) else { return false }
            pull(screw.id)
        }
        return foundWords.count == 1
    }

    mutating func solveRemaining() -> Bool {
        for word in remainingWords {
            for ch in word {
                guard let screw = screws.first(where: { $0.letter == String(ch) && isAccessible($0) }) else { return false }
                pull(screw.id)
            }
        }
        return isComplete
    }
}
