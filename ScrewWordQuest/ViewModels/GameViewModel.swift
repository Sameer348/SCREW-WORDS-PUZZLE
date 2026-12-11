import Foundation
import Observation
import SwiftUI

/// Connects the pure `PuzzleEngine` to the UI: animations, sounds, haptics, coins and saving.
@MainActor
@Observable
final class GameViewModel {
    enum Phase: Equatable {
        case playing
        case paused
        case won(LevelResult)
        case failed
    }

    struct Toast: Equatable, Identifiable {
        let id = UUID()
        let text: String
        let symbol: String
        let tint: Color
    }

    private(set) var engine: PuzzleEngine
    private(set) var phase: Phase = .playing
    private(set) var toast: Toast?
    /// Incremented to trigger the tray "wrong word" shake.
    private(set) var shakeCount = 0
    /// Incremented when a word completes, to flash the target list.
    private(set) var celebrateCount = 0
    private(set) var lastFoundWord: String?
    private(set) var freeUndosLeft = Economy.freeUndosPerLevel
    private(set) var freeShufflesLeft = Economy.freeShufflesPerLevel
    private(set) var newAchievements: [Achievement] = []
    /// Floating "+N" coin bursts shown over the HUD.
    private(set) var coinBursts: [CoinBurst] = []

    struct CoinBurst: Identifiable, Equatable {
        let id = UUID()
        let amount: Int
    }

    @ObservationIgnored private let store: ProgressStore
    @ObservationIgnored private let levels: LevelRepository
    @ObservationIgnored private let dictionary: any WordValidating
    @ObservationIgnored private var sessionStart = Date()
    @ObservationIgnored private var started = false
    @ObservationIgnored private var toastTask: Task<Void, Never>?
    @ObservationIgnored private let audio = AudioManager.shared
    @ObservationIgnored private let haptics = HapticsManager.shared

    init(levelID: Int, levels: LevelRepository, dictionary: any WordValidating, store: ProgressStore) {
        self.levels = levels
        self.dictionary = dictionary
        self.store = store
        let level = levels.level(levelID) ?? levels.levels.first ?? GameViewModel.emptyLevel
        self.engine = PuzzleEngine(level: level, dictionary: dictionary)
    }

    /// Called once when the game screen appears.
    func start() {
        guard !started else { return }
        started = true
        sessionStart = Date()
        store.recordLevelStarted(level.id)
    }

    private static let emptyLevel = LevelData(id: 1, difficulty: .beginner, words: [], columns: 1, rows: 1,
                                              screws: [], planks: [], moveLimit: nil, reward: LevelReward(coins: 0))

    var level: LevelData { engine.level }
    var coins: Int { store.coins }
    var hasNextLevel: Bool { levels.level(level.id + 1) != nil }
    var undoCost: Int { freeUndosLeft > 0 ? 0 : Economy.undoCost }
    var shuffleCost: Int { freeShufflesLeft > 0 ? 0 : Economy.shuffleCost }

    // MARK: - Board interaction

    func tapScrew(_ id: Int) {
        guard phase == .playing else { return }
        let before = engine
        var outcome = TapOutcome.unavailable
        withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
            outcome = engine.tap(screwID: id)
        }
        switch outcome {
        case .loosened:
            audio.play(.screwTurn)
            haptics.play(.turn)
        case .picked:
            audio.play(.screwRemove)
            haptics.play(.pop)
        case .wordCompleted(let word):
            audio.play(.screwRemove)
            handleWordCompleted(word, before: before)
        case .locked:
            audio.play(.tap, volume: 0.6)
            haptics.play(.error)
            if let screw = engine.screw(id) {
                let n = engine.locksRemaining(for: screw)
                showToast("Locked – find \(n) more word\(n == 1 ? "" : "s")", symbol: "lock.fill", tint: Palette.steel)
            }
        case .outOfMoves:
            fail()
        case .unavailable:
            break
        }
        if engine.isFailed, phase == .playing { fail() }
    }

    func returnLetter(at position: Int) {
        guard phase == .playing else { return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { engine.returnFromTray(at: position) }
        audio.play(.screwSelect, volume: 0.7)
        haptics.play(.select)
    }

    func clearTray() {
        guard phase == .playing, !engine.tray.isEmpty else { return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { engine.clearTray() }
        audio.play(.screwTurn, volume: 0.7)
        haptics.play(.soft)
    }

    func submit() {
        guard phase == .playing else { return }
        let before = engine
        var outcome = SubmitOutcome.empty
        withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { outcome = engine.submit() }
        switch outcome {
        case .completed(let word):
            handleWordCompleted(word, before: before)
        case .bonus(let word):
            audio.play(.bonus)
            haptics.play(.success)
            store.recordBonusWord()
            store.earn(Economy.coinsPerBonusWord)
            addCoinBurst(Economy.coinsPerBonusWord)
            showToast("Bonus word \(word)! +\(Economy.coinsPerBonusWord)", symbol: "sparkles", tint: Palette.gold)
            collectAchievements()
        case .alreadyFound(let word):
            audio.play(.tap)
            haptics.play(.soft)
            showToast("\(word) already found", symbol: "checkmark.circle", tint: Palette.steel)
        case .invalid(let word):
            rejectWord("\(word) isn't a word")
        case .tooShort:
            rejectWord("Words need 3+ letters")
        case .empty:
            break
        }
    }

    private func rejectWord(_ message: String) {
        audio.play(.wordWrong)
        haptics.play(.error)
        withAnimation(.default) { shakeCount += 1 }
        showToast(message, symbol: "xmark.circle.fill", tint: Palette.coral)
    }

    private func handleWordCompleted(_ word: String, before: PuzzleEngine) {
        lastFoundWord = word
        celebrateCount += 1
        store.recordWordFound(letters: word.count)
        haptics.play(.success)
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(140))
            self?.audio.play(.wordCorrect)
        }

        let newlyDropped = engine.droppedPlanks.subtracting(before.droppedPlanks)
        if !newlyDropped.isEmpty {
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(380))
                self?.audio.play(.plankDrop)
                self?.haptics.play(.heavy)
            }
        }
        let unlocked = engine.screws.filter { screw in
            screw.status == .seated && engine.locksRemaining(for: screw) == 0
                && before.locksRemaining(for: screw) > 0
        }
        if !unlocked.isEmpty {
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(520))
                self?.audio.play(.unlock)
            }
        }
        if engine.locksReleased && !before.locksReleased {
            showToast("Pressure release! All locks open", symbol: "lock.open.fill", tint: Palette.mint)
        }
        collectAchievements()
        if engine.isComplete {
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(850))
                self?.win()
            }
        }
    }

    // MARK: - Tools

    func undo() {
        guard phase == .playing, engine.canUndo else { return }
        let cost = undoCost
        guard cost == 0 || store.spend(cost) else { return notEnoughCoins() }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { _ = engine.undo() }
        if freeUndosLeft > 0 { freeUndosLeft -= 1 }
        audio.play(.screwTurn)
        haptics.play(.soft)
    }

    func hint() {
        guard phase == .playing else { return }
        guard store.spend(Economy.hintCost) else { return notEnoughCoins() }
        var result: HintResult?
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { result = engine.hint() }
        guard result != nil else {
            store.earn(Economy.hintCost)  // nothing to hint: refund
            return
        }
        store.recordHintUsed()
        audio.play(.bonus, volume: 0.8)
        haptics.play(.select)
    }

    func shuffle() {
        guard phase == .playing else { return }
        let cost = shuffleCost
        guard cost == 0 || store.canAfford(cost) else { return notEnoughCoins() }
        var shuffled = false
        withAnimation(.spring(response: 0.55, dampingFraction: 0.7)) { shuffled = engine.shuffle() }
        guard shuffled else { return }
        if cost > 0 { store.spend(cost) } else { freeShufflesLeft -= 1 }
        audio.play(.screwTurn)
        haptics.play(.turn)
    }

    private func notEnoughCoins() {
        audio.play(.wordWrong, volume: 0.6)
        haptics.play(.error)
        showToast("Not enough coins – finish levels to earn more", symbol: "dollarsign.circle", tint: Palette.coral)
    }

    // MARK: - Flow

    func pause() {
        guard phase == .playing else { return }
        audio.play(.tap)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { phase = .paused }
        recordPlayTime()
    }

    func resume() {
        guard phase == .paused else { return }
        audio.play(.tap)
        sessionStart = Date()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { phase = .playing }
    }

    func restart() {
        load(levelID: level.id)
    }

    func nextLevel() {
        guard hasNextLevel else { return }
        load(levelID: level.id + 1)
    }

    /// Spend coins for extra moves after running out.
    func buyExtraMoves() {
        guard phase == .failed, level.moveLimit != nil else { return }
        guard store.spend(Economy.extraMovesCost) else { return notEnoughCoins() }
        engine.addMoves(Economy.extraMovesAmount)
        audio.play(.coin)
        haptics.play(.success)
        sessionStart = Date()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { phase = .playing }
    }

    func leave() {
        if phase == .playing || phase == .paused { recordPlayTime() }
    }

    func dismissAchievements() {
        newAchievements.removeAll()
    }

    private func load(levelID: Int) {
        guard let level = levels.level(levelID) else { return }
        recordPlayTime()
        audio.play(.tap)
        withAnimation(.easeInOut(duration: 0.4)) {
            engine = PuzzleEngine(level: level, dictionary: dictionary)
            phase = .playing
            freeUndosLeft = Economy.freeUndosPerLevel
            freeShufflesLeft = Economy.freeShufflesPerLevel
            lastFoundWord = nil
            newAchievements = []
        }
        sessionStart = Date()
        store.recordLevelStarted(level.id)
    }

    private func win() {
        guard engine.isComplete, phase == .playing || phase == .paused else { return }
        recordPlayTime()
        let result = ScoreCalculator.result(for: engine, previousStars: store.stars(for: level.id))
        store.recordLevelCompleted(result)
        collectAchievements()
        audio.play(.levelComplete)
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(600))
            self?.audio.play(.victory, volume: 0.8)
            self?.audio.play(.coin)
        }
        haptics.play(.success)
        HapticsManager.shared.vibrate()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { phase = .won(result) }
    }

    private func fail() {
        guard phase == .playing else { return }
        recordPlayTime()
        store.recordLevelFailed()
        audio.play(.levelFailed)
        haptics.play(.error)
        HapticsManager.shared.vibrate()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { phase = .failed }
    }

    private func collectAchievements() {
        let fresh = store.takePendingAchievements()
        guard !fresh.isEmpty else { return }
        newAchievements.append(contentsOf: fresh)
        let reward = fresh.reduce(0) { $0 + $1.reward }
        addCoinBurst(reward)
        if phase == .playing, let first = fresh.first {
            showToast("Achievement: \(first.title)  +\(first.reward)", symbol: first.symbol, tint: Palette.gold)
        }
    }

    private func addCoinBurst(_ amount: Int) {
        let burst = CoinBurst(amount: amount)
        coinBursts.append(burst)
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1.2))
            self?.coinBursts.removeAll { $0.id == burst.id }
        }
    }

    private func recordPlayTime() {
        store.addPlayTime(Date().timeIntervalSince(sessionStart))
        sessionStart = Date()
    }

    private func showToast(_ text: String, symbol: String, tint: Color) {
        toastTask?.cancel()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
            toast = Toast(text: text, symbol: symbol, tint: tint)
        }
        toastTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(1.8))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.3)) { self?.toast = nil }
        }
    }
}
