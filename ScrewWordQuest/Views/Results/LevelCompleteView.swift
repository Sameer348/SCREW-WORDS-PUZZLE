import SwiftUI

/// Victory screen: confetti, stars popping in, coin breakdown and next/replay buttons.
struct LevelCompleteView: View {
    let result: LevelResult
    let level: LevelData
    let achievements: [Achievement]
    let hasNext: Bool
    let next: () -> Void
    let replay: () -> Void
    let levels: () -> Void

    @State private var appeared = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            ConfettiView().ignoresSafeArea().allowsHitTesting(false)

            Panel {
                VStack(spacing: 14) {
                    Text(hasNext ? "Level Complete!" : "All Levels Done!")
                        .font(.game(30))
                        .foregroundStyle(LinearGradient(colors: [.white, Palette.gold], startPoint: .top, endPoint: .bottom))
                        .multilineTextAlignment(.center)
                    Text("Level \(level.id) · \(level.difficulty.title)")
                        .font(.game(15, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                    StarRow(stars: result.stars, size: 44, animated: true)
                        .padding(.vertical, 4)

                    VStack(spacing: 6) {
                        RewardLine(label: result.isFirstClear ? "Level reward" : "Replay reward", value: result.baseCoins)
                        if result.starCoins > 0 { RewardLine(label: "Star bonus", value: result.starCoins) }
                        if result.flawlessBonus > 0 { RewardLine(label: "Flawless!", value: result.flawlessBonus) }
                        if result.bonusWordCoins > 0 { RewardLine(label: "Bonus words", value: result.bonusWordCoins) }
                        ForEach(achievements) { achievement in
                            RewardLine(label: "🏆 \(achievement.title)", value: achievement.reward)
                        }
                        Divider().overlay(.white.opacity(0.3))
                        HStack {
                            Text("Score \(result.score)")
                                .font(.game(16, weight: .bold))
                                .foregroundStyle(.white.opacity(0.8))
                            Spacer()
                            CoinIcon(size: 22)
                            Text("+\(result.totalCoins + achievements.reduce(0) { $0 + $1.reward })")
                                .font(.game(22))
                                .foregroundStyle(Palette.gold)
                        }
                    }
                    .padding(14)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.black.opacity(0.25)))

                    if hasNext {
                        Button(action: next) { Label("Next Level", systemImage: "arrow.right") }
                            .buttonStyle(ChunkyButtonStyle(top: Palette.mint, bottom: Palette.mintDark))
                    }
                    HStack(spacing: 12) {
                        Button(action: replay) { Label("Replay", systemImage: "arrow.counterclockwise") }
                            .buttonStyle(ChunkyButtonStyle(top: Palette.sky, bottom: Palette.skyDark, height: 48))
                        Button(action: levels) { Label("Levels", systemImage: "square.grid.3x3.fill") }
                            .buttonStyle(ChunkyButtonStyle(top: Color(hex: 0xAE76F0), bottom: Color(hex: 0x6331A8), height: 48))
                    }
                    .font(.game(18))
                }
            }
            .frame(maxWidth: 400)
            .padding(22)
            .scaleEffect(appeared ? 1 : 0.6)
            .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.65)) { appeared = true }
        }
    }
}

private struct RewardLine: View {
    let label: String
    let value: Int

    var body: some View {
        HStack {
            Text(label).font(.game(15, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
            Spacer()
            Text("+\(value)").font(.game(16)).foregroundStyle(Palette.gold)
        }
    }
}

/// Out-of-moves screen.
struct LevelFailedView: View {
    let canBuyMoves: Bool
    let coins: Int
    let buyMoves: () -> Void
    let retry: () -> Void
    let levels: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            Panel {
                VStack(spacing: 16) {
                    Image(systemName: "wrench.and.screwdriver.fill")
                        .font(.system(size: 50, weight: .bold))
                        .foregroundStyle(Palette.coral)
                        .symbolEffect(.pulse)
                    Text("Out of Moves")
                        .font(.game(32))
                        .foregroundStyle(.white)
                    Text("The screws held tight this time. Try again – fewer wrong guesses saves moves!")
                        .font(.game(15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.75))
                        .multilineTextAlignment(.center)
                    if canBuyMoves {
                        Button(action: buyMoves) {
                            HStack(spacing: 8) {
                                Text("+\(Economy.extraMovesAmount) Moves")
                                CoinIcon(size: 22)
                                Text("\(Economy.extraMovesCost)")
                            }
                        }
                        .buttonStyle(ChunkyButtonStyle(top: Palette.gold, bottom: Palette.goldDark))
                        .disabled(coins < Economy.extraMovesCost)
                        .opacity(coins < Economy.extraMovesCost ? 0.5 : 1)
                    }
                    Button(action: retry) { Label("Retry", systemImage: "arrow.counterclockwise") }
                        .buttonStyle(ChunkyButtonStyle(top: Palette.mint, bottom: Palette.mintDark))
                    Button(action: levels) { Label("Level Select", systemImage: "square.grid.3x3.fill") }
                        .buttonStyle(ChunkyButtonStyle(top: Color(hex: 0xAE76F0), bottom: Color(hex: 0x6331A8), height: 48))
                }
            }
            .frame(maxWidth: 380)
            .padding(24)
        }
    }
}
