import SwiftUI

/// Main menu: logo, play button, progress and links to the other screens.
struct HomeView: View {
    @Environment(AppModel.self) private var app
    @State private var floatUp = false
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        let store = app.store
        let next = store.nextLevel
        let total = app.levels.count
        ZStack {
            GameBackground()
            VStack(spacing: 22) {
                HStack {
                    CoinBadge(coins: store.coins)
                    Spacer()
                    IconCircle(symbol: "gearshape.fill", label: "Settings") { tap(); app.go(.settings) }
                }
                .padding(.horizontal, 20)

                Spacer(minLength: 0)
                GameLogo()
                    .scaleEffect(sizeClass == .regular ? 1.7 : 1)  // fill the larger iPad canvas
                    .offset(y: floatUp ? -6 : 6)
                Spacer(minLength: 0)

                VStack(spacing: 14) {
                    ProgressCard(completed: store.progress.completedLevels, total: total,
                                 stars: store.progress.totalStars)
                    Button { tap(); app.play(level: next) } label: {
                        VStack(spacing: 0) {
                            Text(store.progress.completedLevels == 0 ? "PLAY" : "CONTINUE")
                                .font(.game(30, weight: .black))
                            Text("Level \(next)")
                                .font(.game(14, weight: .bold))
                                .opacity(0.9)
                        }
                    }
                    .buttonStyle(ChunkyButtonStyle(top: Palette.mint, bottom: Palette.mintDark, height: 78, depth: 7))
                    .accessibilityLabel("Play level \(next)")

                    HStack(spacing: 12) {
                        MenuTile(symbol: "square.grid.3x3.fill", title: "Levels", tint: Palette.sky) { tap(); app.go(.levels) }
                        MenuTile(symbol: "chart.bar.fill", title: "Stats", tint: Color(hex: 0xAE76F0)) { tap(); app.go(.statistics) }
                        MenuTile(symbol: "questionmark.circle.fill", title: "How to", tint: Color(hex: 0xFF9F4A)) { tap(); app.go(.tutorial) }
                    }
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: 520)

                Text("Free · No ads · No tracking · Works offline")
                    .font(.game(12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
                    .padding(.bottom, 8)
            }
            .padding(.vertical, 12)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { floatUp = true }
        }
    }

    private func tap() {
        AudioManager.shared.play(.tap)
        HapticsManager.shared.play(.select)
    }
}

private struct ProgressCard: View {
    let completed: Int
    let total: Int
    let stars: Int

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Progress")
                    .font(.game(13, weight: .bold))
                    .foregroundStyle(.white.opacity(0.65))
                ProgressBar(value: total == 0 ? 0 : Double(completed) / Double(total))
                Text("\(completed) / \(total) levels")
                    .font(.game(15, weight: .bold))
                    .foregroundStyle(.white)
            }
            Divider().frame(height: 44).overlay(.white.opacity(0.2))
            VStack(spacing: 2) {
                Image(systemName: "star.fill")
                    .font(.system(size: 22, weight: .black))
                    .foregroundStyle(Palette.gold)
                Text("\(stars)")
                    .font(.game(18))
                    .foregroundStyle(.white)
            }
            .frame(width: 60)
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.black.opacity(0.25)))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 1.5))
        .accessibilityElement(children: .combine)
    }
}

private struct MenuTile: View {
    let symbol: String
    let title: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: symbol).font(.system(size: 24, weight: .bold))
                Text(title).font(.game(14, weight: .bold))
            }
        }
        .buttonStyle(ChunkyButtonStyle(top: tint, bottom: tint.blend(.black, 0.35), height: 76, depth: 5))
    }
}

struct IconCircle: View {
    let symbol: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 46, height: 46)
                .background(Circle().fill(.white.opacity(0.16)))
                .overlay(Circle().strokeBorder(.white.opacity(0.2), lineWidth: 1.5))
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }
}
