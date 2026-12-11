import SwiftUI

/// Interactive tutorial on a small real board, driven by the same `PuzzleEngine` as the game.
struct TutorialView: View {
    @Environment(AppModel.self) private var app
    @State private var engine: PuzzleEngine?
    @State private var step = 0
    @State private var shake = 0
    @Namespace private var letterSpace

    /// Hand-built lesson board: CAT is free, SUN is locked until one word is found, U is tight.
    static let lesson = LevelData(
        id: 0, difficulty: .beginner, words: ["CAT", "SUN"], columns: 3, rows: 2,
        screws: [
            ScrewData(id: 0, letter: "T", x: 0.17, y: 0.25, lock: 0, turns: 1, plank: 0, color: 4),
            ScrewData(id: 1, letter: "C", x: 0.5, y: 0.27, lock: 0, turns: 1, plank: 0, color: 0),
            ScrewData(id: 2, letter: "A", x: 0.83, y: 0.24, lock: 0, turns: 1, plank: 0, color: 2),
            ScrewData(id: 3, letter: "N", x: 0.17, y: 0.75, lock: 1, turns: 1, plank: 1, color: 5),
            ScrewData(id: 4, letter: "U", x: 0.5, y: 0.74, lock: 1, turns: 2, plank: 1, color: 3),
            ScrewData(id: 5, letter: "S", x: 0.83, y: 0.76, lock: 1, turns: 1, plank: 1, color: 6),
        ],
        planks: [
            PlankData(id: 0, x: 0.02, y: 0.02, w: 0.96, h: 0.46, angle: -1.5, style: 0),
            PlankData(id: 1, x: 0.02, y: 0.52, w: 0.96, h: 0.46, angle: 1.2, style: 2),
        ],
        moveLimit: nil, reward: LevelReward(coins: 0))

    private var steps: [(title: String, text: String, symbol: String)] {
        [
            ("Welcome, Mechanic!", "Every screw on the board carries a letter. Unscrew letters to spell the hidden words shown at the top.", "wrench.and.screwdriver.fill"),
            ("Spell CAT", "Tap C, then A, then T. Each tap unscrews one screw and its letter flies to the tray.", "hand.tap.fill"),
            ("Locks & Tight Screws", "Nice! Finding a word removes its screws, and empty planks fall away. Steel caps show how many words open them – they're open now. Tight screws (↻2) need extra taps. Spell SUN!", "lock.open.fill"),
            ("Your Toolbox", "Tap a tray letter to screw it back. ✓ checks any other real word for bonus coins. Undo rewinds, Shuffle mixes the free letters, and Hint reveals a letter. Coins come from finishing levels – everything is free.", "lightbulb.fill"),
        ]
    }

    var body: some View {
        ZStack {
            GameBackground(tint: Palette.mint)
            VStack(spacing: 14) {
                HStack {
                    Spacer()
                    Button("Skip") { finish() }
                        .font(.game(16, weight: .bold))
                        .foregroundStyle(.white.opacity(0.75))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(.white.opacity(0.12)))
                }
                .padding(.horizontal, 20)

                let current = steps[min(step, steps.count - 1)]
                Panel {
                    VStack(spacing: 10) {
                        Image(systemName: current.symbol)
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(Palette.gold)
                            .symbolEffect(.bounce, value: step)
                        Text(current.title)
                            .font(.game(24))
                            .foregroundStyle(.white)
                        Text(current.text)
                            .font(.game(15, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.85))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity)
                }
                .id(step)
                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                        removal: .move(edge: .leading).combined(with: .opacity)))
                .padding(.horizontal, 20)

                if let engine {
                    TargetWordsView(engine: engine, celebrateCount: engine.foundWords.count)
                        .padding(.horizontal, 20)
                    BoardView(engine: engine, namespace: letterSpace) { tap($0) }
                        .frame(maxHeight: 300)
                        .padding(.horizontal, 20)
                        .opacity(step == 0 || step == 3 ? 0.5 : 1)
                        .allowsHitTesting(step == 1 || step == 2)
                    WordTrayView(engine: engine, namespace: letterSpace, shakeCount: shake,
                                 onReturn: { index in
                                     withAnimation(.spring(response: 0.4)) { self.engine?.returnFromTray(at: index) }
                                     AudioManager.shared.play(.screwSelect)
                                 },
                                 onClear: {
                                     withAnimation(.spring(response: 0.4)) { self.engine?.clearTray() }
                                 },
                                 onSubmit: submit)
                        .padding(.horizontal, 20)
                        .allowsHitTesting(step == 1 || step == 2)
                }

                Spacer(minLength: 0)

                if step == 0 {
                    Button("Let's go!") { advance() }
                        .buttonStyle(ChunkyButtonStyle(top: Palette.mint, bottom: Palette.mintDark))
                        .padding(.horizontal, 30)
                } else if step == 3 {
                    Button("Start Playing") { finish() }
                        .buttonStyle(ChunkyButtonStyle(top: Palette.mint, bottom: Palette.mintDark))
                        .padding(.horizontal, 30)
                }
            }
            .padding(.vertical, 10)
            .frame(maxWidth: 600)
        }
        .onAppear {
            if engine == nil { engine = PuzzleEngine(level: Self.lesson, dictionary: app.dictionary) }
        }
    }

    private func tap(_ id: Int) {
        guard var current = engine else { return }
        var outcome = TapOutcome.unavailable
        withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) {
            outcome = current.tap(screwID: id)
            engine = current
        }
        switch outcome {
        case .loosened: AudioManager.shared.play(.screwTurn); HapticsManager.shared.play(.turn)
        case .picked: AudioManager.shared.play(.screwRemove); HapticsManager.shared.play(.pop)
        case .wordCompleted:
            AudioManager.shared.play(.wordCorrect)
            HapticsManager.shared.play(.success)
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(700))
                advance()
            }
        case .locked:
            AudioManager.shared.play(.wordWrong, volume: 0.6)
            HapticsManager.shared.play(.error)
        default: break
        }
    }

    private func submit() {
        guard var current = engine else { return }
        var outcome = SubmitOutcome.empty
        withAnimation(.spring(response: 0.42)) {
            outcome = current.submit()
            engine = current
        }
        if case .invalid = outcome {
            AudioManager.shared.play(.wordWrong)
            withAnimation { shake += 1 }
        }
    }

    private func advance() {
        AudioManager.shared.play(.tap)
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { step = min(step + 1, steps.count - 1) }
    }

    private func finish() {
        AudioManager.shared.play(.tap)
        app.store.markTutorialSeen()
        app.goBack()
    }
}
