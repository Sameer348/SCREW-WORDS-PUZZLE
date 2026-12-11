import SwiftUI

/// The main gameplay screen.
struct GameView: View {
    @Environment(AppModel.self) private var app
    @State private var model: GameViewModel
    @Namespace private var letterSpace

    init(model: GameViewModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ZStack {
            GameBackground(tint: Palette.difficulty(model.level.difficulty).0)

            VStack(spacing: 12) {
                HUDView(model: model, onPause: model.pause)
                TargetWordsView(engine: model.engine, celebrateCount: model.celebrateCount)
                BoardView(engine: model.engine, namespace: letterSpace, onTap: model.tapScrew)
                    .frame(maxHeight: .infinity)
                    .id(model.level.id)
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .move(edge: .leading).combined(with: .opacity)))
                WordTrayView(engine: model.engine, namespace: letterSpace, shakeCount: model.shakeCount,
                             onReturn: model.returnLetter, onClear: model.clearTray, onSubmit: model.submit)
                ToolbarRow(model: model)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 6)
            .frame(maxWidth: 680)
            .disabled(model.phase != .playing)

            if let toast = model.toast {
                ToastView(toast: toast)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.top, 118)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
                    .zIndex(5)
            }

            overlay
        }
        .onAppear { model.start() }
        .onDisappear { model.leave() }
    }

    @ViewBuilder private var overlay: some View {
        switch model.phase {
        case .playing:
            EmptyView()
        case .paused:
            PauseMenuView(
                resume: model.resume,
                restart: model.restart,
                howToPlay: { model.leave(); app.go(.tutorial) },
                menu: { model.leave(); app.go(.home) }
            )
            .transition(.opacity.combined(with: .scale(scale: 0.92)))
            .zIndex(10)
        case .won(let result):
            LevelCompleteView(
                result: result,
                level: model.level,
                achievements: model.newAchievements,
                hasNext: model.hasNextLevel,
                next: model.nextLevel,
                replay: model.restart,
                levels: { app.go(.levels) }
            )
            .transition(.opacity)
            .zIndex(10)
        case .failed:
            LevelFailedView(
                canBuyMoves: model.level.moveLimit != nil,
                coins: model.coins,
                buyMoves: model.buyExtraMoves,
                retry: model.restart,
                levels: { app.go(.levels) }
            )
            .transition(.opacity.combined(with: .scale(scale: 0.92)))
            .zIndex(10)
        }
    }
}

/// Top bar: pause, level title, coins, word progress and moves.
private struct HUDView: View {
    let model: GameViewModel
    let onPause: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Button(action: onPause) {
                    Image(systemName: "pause.fill")
                        .font(.system(size: 18, weight: .black))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(.white.opacity(0.16)))
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Pause")

                Spacer()
                VStack(spacing: 0) {
                    Text("Level \(model.level.id)")
                        .font(.game(24))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.3), radius: 1, y: 2)
                    Text(model.level.difficulty.title.uppercased())
                        .font(.game(11, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(Palette.difficulty(model.level.difficulty).0)
                }
                Spacer()
                ZStack(alignment: .bottom) {
                    CoinBadge(coins: model.coins)
                    ForEach(model.coinBursts) { burst in
                        CoinBurstView(amount: burst.amount)
                    }
                }
            }
            HStack(spacing: 10) {
                ProgressBar(value: model.engine.progress)
                Text("\(model.engine.foundWords.count)/\(model.level.words.count)")
                    .font(.game(13, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
                    .monospacedDigit()
                if let left = model.engine.movesLeft {
                    HStack(spacing: 4) {
                        Image(systemName: "hand.tap.fill").font(.system(size: 12, weight: .bold))
                        Text("\(left)")
                            .font(.game(14))
                            .contentTransition(.numericText(value: Double(left)))
                            .monospacedDigit()
                    }
                    .foregroundStyle(left <= 5 ? Palette.coral : .white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(.black.opacity(0.3)))
                    .accessibilityLabel("\(left) moves left")
                }
            }
        }
        .padding(.top, 4)
    }
}

private struct CoinBurstView: View {
    let amount: Int
    @State private var rise = false

    var body: some View {
        Text("+\(amount)")
            .font(.game(18))
            .foregroundStyle(Palette.gold)
            .shadow(color: .black.opacity(0.5), radius: 1, y: 1)
            .offset(y: rise ? 40 : 10)
            .opacity(rise ? 0 : 1)
            .onAppear { withAnimation(.easeOut(duration: 1.1)) { rise = true } }
            .allowsHitTesting(false)
    }
}

struct ProgressBar: View {
    let value: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(.black.opacity(0.3))
                Capsule()
                    .fill(LinearGradient(colors: [Palette.mint, Color(hex: 0x74D67F)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(10, geo.size.width * value))
                    .overlay(Capsule().fill(.white.opacity(0.3)).frame(height: 3).padding(.horizontal, 6).offset(y: -2))
                    .animation(.spring(response: 0.5, dampingFraction: 0.7), value: value)
            }
        }
        .frame(height: 12)
        .accessibilityLabel("Progress \(Int(value * 100)) percent")
    }
}

/// Undo / Shuffle / Hint tools with their coin costs.
private struct ToolbarRow: View {
    let model: GameViewModel

    var body: some View {
        HStack {
            ToolButton(symbol: "arrow.uturn.backward.circle", label: "Undo", cost: model.undoCost,
                       tint: Palette.sky, enabled: model.engine.canUndo, action: model.undo)
            Spacer()
            ToolButton(symbol: "shuffle", label: "Shuffle", cost: model.shuffleCost,
                       tint: Color(hex: 0xAE76F0), action: model.shuffle)
            Spacer()
            ToolButton(symbol: "lightbulb.fill", label: "Hint", cost: Economy.hintCost,
                       tint: Color(hex: 0xFF9F4A), action: model.hint)
            Spacer()
            ToolButton(symbol: "arrow.counterclockwise", label: "Restart", tint: Palette.coral, action: model.restart)
        }
        .padding(.horizontal, 12)
    }
}

private struct ToastView: View {
    let toast: GameViewModel.Toast

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: toast.symbol)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(toast.tint)
            Text(toast.text)
                .font(.game(15, weight: .bold))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Capsule().fill(Palette.ink.opacity(0.92)))
        .overlay(Capsule().strokeBorder(toast.tint.opacity(0.7), lineWidth: 2))
        .shadow(color: .black.opacity(0.4), radius: 10, y: 5)
        .accessibilityAddTraits(.updatesFrequently)
    }
}
