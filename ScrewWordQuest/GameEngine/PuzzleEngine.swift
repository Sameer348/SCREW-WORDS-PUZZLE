import Foundation

/// Anything that can tell whether a word is a real English word.
protocol WordValidating: Sendable {
    func contains(_ word: String) -> Bool
}

enum ScrewStatus: Sendable, Equatable {
    /// In its hole on the board.
    case seated
    /// Unscrewed and waiting in the word tray.
    case inTray
    /// Used in a completed word; gone for good.
    case removed
}

/// Live, mutable state of one screw during play.
struct ScrewState: Identifiable, Sendable, Equatable {
    let id: Int
    var letter: String
    let x: Double
    let y: Double
    let lock: Int
    let turnsRequired: Int
    var turnsDone: Int
    let plank: Int
    let color: Int
    var status: ScrewStatus

    var turnsRemaining: Int { max(0, turnsRequired - turnsDone) }

    init(_ data: ScrewData) {
        id = data.id
        letter = data.letter
        x = data.x
        y = data.y
        lock = data.lock
        turnsRequired = max(1, data.turns)
        turnsDone = 0
        plank = data.plank
        color = data.color
        status = .seated
    }
}

enum TapOutcome: Equatable, Sendable {
    /// A tight screw turned but is not out yet.
    case loosened(remaining: Int)
    /// The screw came out and its letter went to the tray.
    case picked
    /// The pick completed a target word.
    case wordCompleted(String)
    /// The screw is still capped by a lock.
    case locked
    /// Not a valid target (already used, finished level, unknown id).
    case unavailable
    /// No moves remain.
    case outOfMoves
}

enum SubmitOutcome: Equatable, Sendable {
    case completed(String)
    case bonus(String)
    case alreadyFound(String)
    case invalid(String)
    case tooShort
    case empty
}

struct HintResult: Equatable, Sendable {
    let word: String
    let revealedCount: Int
    let screwID: Int?
}

/// The pure, UI-independent puzzle rules. Value type: copying it copies the whole game.
struct PuzzleEngine: Sendable {
    let level: LevelData
    private let dictionary: any WordValidating

    private(set) var screws: [ScrewState]
    /// Screw ids currently in the tray, in the order they were picked.
    private(set) var tray: [Int] = []
    private(set) var foundWords: [String] = []
    private(set) var bonusWords: [String] = []
    private(set) var movesUsed = 0
    private(set) var extraMoves = 0
    private(set) var hintsUsed = 0
    private(set) var mistakes = 0
    /// Number of letters revealed by hints, per target word.
    private(set) var revealed: [String: Int] = [:]
    /// Set when the board would otherwise be stuck; every lock pops open.
    private(set) var locksReleased = false
    private(set) var hintedScrewID: Int?

    private struct Snapshot: Sendable {
        let screws: [ScrewState]
        let tray: [Int]
        let foundWords: [String]
        let bonusWords: [String]
        let movesUsed: Int
        let mistakes: Int
        let locksReleased: Bool
    }

    private var history: [Snapshot] = []
    private static let maxHistory = 60

    init(level: LevelData, dictionary: any WordValidating) {
        self.level = level
        self.dictionary = dictionary
        self.screws = level.screws.map(ScrewState.init)
    }

    // MARK: - Derived state

    var remainingWords: [String] { level.words.filter { !foundWords.contains($0) } }
    var isComplete: Bool { foundWords.count == level.words.count }
    var moveLimit: Int? { level.moveLimit.map { $0 + extraMoves } }
    var movesLeft: Int? { moveLimit.map { max(0, $0 - movesUsed) } }
    var isFailed: Bool { !isComplete && (movesLeft.map { $0 == 0 } ?? false) }
    var isFinished: Bool { isComplete || isFailed }
    var trayWord: String { tray.compactMap { screw($0)?.letter }.joined() }
    var canUndo: Bool { !history.isEmpty && !isComplete }
    var progress: Double { level.words.isEmpty ? 1 : Double(foundWords.count) / Double(level.words.count) }

    func screw(_ id: Int) -> ScrewState? {
        screws.indices.contains(id) && screws[id].id == id ? screws[id] : screws.first { $0.id == id }
    }

    /// How many more words must be found before this screw unlocks.
    func locksRemaining(for screw: ScrewState) -> Int {
        locksReleased ? 0 : max(0, screw.lock - foundWords.count)
    }

    func isAccessible(_ screw: ScrewState) -> Bool {
        screw.status == .seated && locksRemaining(for: screw) == 0
    }

    /// Planks whose screws are all used up – they have fallen off the board.
    var droppedPlanks: Set<Int> {
        var result = Set<Int>()
        for plank in level.planks {
            let held = screws.filter { $0.plank == plank.id }
            if !held.isEmpty, held.allSatisfy({ $0.status == .removed }) { result.insert(plank.id) }
        }
        return result
    }

    // MARK: - Actions

    /// Tap a screw on the board: loosen it, or pull it out into the tray.
    @discardableResult
    mutating func tap(screwID: Int) -> TapOutcome {
        guard !isFinished, let index = screws.firstIndex(where: { $0.id == screwID }) else { return .unavailable }
        let current = screws[index]
        guard current.status == .seated else { return .unavailable }
        guard locksRemaining(for: current) == 0 else { return .locked }
        if let left = movesLeft, left <= 0 { return .outOfMoves }

        pushHistory()
        movesUsed += 1
        if hintedScrewID == screwID { hintedScrewID = nil }
        screws[index].turnsDone += 1
        if screws[index].turnsDone < screws[index].turnsRequired {
            return .loosened(remaining: screws[index].turnsRemaining)
        }
        screws[index].status = .inTray
        tray.append(screwID)

        let word = trayWord
        if remainingWords.contains(word) {
            completeTrayWord(word)
            return .wordCompleted(word)
        }
        return .picked
    }

    /// Put a tray letter back into its hole.
    mutating func returnFromTray(at position: Int) {
        guard tray.indices.contains(position), !isFinished else { return }
        pushHistory()
        let id = tray.remove(at: position)
        reseat(id)
    }

    /// Return every tray letter to the board.
    mutating func clearTray() {
        guard !tray.isEmpty, !isFinished else { return }
        pushHistory()
        returnAllTrayLetters()
    }

    /// Check the tray against the targets and the dictionary.
    @discardableResult
    mutating func submit() -> SubmitOutcome {
        let word = trayWord
        guard !word.isEmpty, !isFinished else { return .empty }
        if remainingWords.contains(word) {
            pushHistory()
            completeTrayWord(word)
            return .completed(word)
        }
        guard word.count >= 3 else { return .tooShort }
        pushHistory()
        if bonusWords.contains(word) || foundWords.contains(word) {
            returnAllTrayLetters()
            return .alreadyFound(word)
        }
        if dictionary.contains(word.lowercased()) {
            bonusWords.append(word)
            returnAllTrayLetters()
            return .bonus(word)
        }
        mistakes += 1
        returnAllTrayLetters()
        return .invalid(word)
    }

    /// Restore the state before the last action. Hint usage is never refunded.
    @discardableResult
    mutating func undo() -> Bool {
        guard canUndo, let snapshot = history.popLast() else { return false }
        screws = snapshot.screws
        tray = snapshot.tray
        foundWords = snapshot.foundWords
        bonusWords = snapshot.bonusWords
        movesUsed = snapshot.movesUsed
        mistakes = snapshot.mistakes
        locksReleased = snapshot.locksReleased
        hintedScrewID = nil
        return true
    }

    /// Reveal the next letter of the first unsolved word and point at a screw that carries it.
    @discardableResult
    mutating func hint() -> HintResult? {
        guard !isFinished else { return nil }
        let remaining = remainingWords
        guard let target = remaining.first(where: { (revealed[$0] ?? 0) < $0.count }) ?? remaining.first else { return nil }
        hintsUsed += 1
        let count = min(target.count, (revealed[target] ?? 0) + 1)
        revealed[target] = count

        // Point at the next letter needed, continuing the tray if it already spells the word's start.
        let current = trayWord
        let nextIndex = target.hasPrefix(current) ? current.count : 0
        let letters = Array(target)
        var screwID: Int?
        if nextIndex < letters.count {
            let needed = String(letters[nextIndex])
            screwID = screws.first { $0.letter == needed && isAccessible($0) }?.id
        }
        hintedScrewID = screwID
        return HintResult(word: target, revealedCount: count, screwID: screwID)
    }

    /// Swap letters between the free screws on the board. Never changes which letters are reachable.
    @discardableResult
    mutating func shuffle<R: RandomNumberGenerator>(using rng: inout R) -> Bool {
        let free = screws.indices.filter { isAccessible(screws[$0]) }
        guard free.count > 1, !isFinished else { return false }
        pushHistory()
        let letters = free.map { screws[$0].letter }
        var shuffled = letters.shuffled(using: &rng)
        if shuffled == letters, Set(letters).count > 1 {
            shuffled = Array(shuffled.dropFirst()) + [shuffled[0]]
        }
        for (i, index) in free.enumerated() { screws[index].letter = shuffled[i] }
        hintedScrewID = nil
        return true
    }

    mutating func shuffle() -> Bool {
        var rng = SystemRandomNumberGenerator()
        return shuffle(using: &rng)
    }

    /// Grant extra moves (bought with coins after running out).
    mutating func addMoves(_ count: Int) {
        guard level.moveLimit != nil, count > 0 else { return }
        extraMoves += count
    }

    // MARK: - Internals

    private mutating func pushHistory() {
        history.append(Snapshot(screws: screws, tray: tray, foundWords: foundWords, bonusWords: bonusWords,
                                movesUsed: movesUsed, mistakes: mistakes, locksReleased: locksReleased))
        if history.count > Self.maxHistory { history.removeFirst(history.count - Self.maxHistory) }
    }

    private mutating func reseat(_ id: Int) {
        guard let index = screws.firstIndex(where: { $0.id == id }) else { return }
        screws[index].status = .seated
        // A returned screw sits loose: one tap pulls it out again.
        screws[index].turnsDone = screws[index].turnsRequired - 1
    }

    private mutating func returnAllTrayLetters() {
        let ids = tray
        tray.removeAll()
        ids.forEach { reseat($0) }
    }

    private mutating func completeTrayWord(_ word: String) {
        for id in tray {
            if let index = screws.firstIndex(where: { $0.id == id }) { screws[index].status = .removed }
        }
        tray.removeAll()
        foundWords.append(word)
        revealed[word] = word.count
        hintedScrewID = nil
        if !isComplete && !hasFormableWord() { locksReleased = true }
    }

    /// True if at least one remaining word can be spelled from the letters the player can reach now.
    func hasFormableWord() -> Bool {
        var pool: [String: Int] = [:]
        for screw in screws where isAccessible(screw) || screw.status == .inTray { pool[screw.letter, default: 0] += 1 }
        return remainingWords.contains { word in
            var counts = pool
            for ch in word {
                let key = String(ch)
                guard let n = counts[key], n > 0 else { return false }
                counts[key] = n - 1
            }
            return true
        }
    }
}
