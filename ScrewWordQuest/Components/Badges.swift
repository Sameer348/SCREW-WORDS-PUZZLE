import SwiftUI

/// A shiny gold coin drawn with gradients.
struct CoinIcon: View {
    var size: CGFloat = 26

    var body: some View {
        ZStack {
            Circle().fill(Palette.goldDark)
                .offset(y: size * 0.06)
            Circle().fill(LinearGradient(colors: [Color(hex: 0xFFE08A), Palette.gold, Color(hex: 0xE59A1A)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().strokeBorder(Color(hex: 0xFFF1C2).opacity(0.9), lineWidth: size * 0.07)
                .padding(size * 0.14)
            Image(systemName: "star.fill")
                .font(.system(size: size * 0.38, weight: .black))
                .foregroundStyle(Palette.goldDark.opacity(0.85))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Coin balance pill with an animated counter.
struct CoinBadge: View {
    let coins: Int

    var body: some View {
        HStack(spacing: 6) {
            CoinIcon(size: 24)
            Text("\(coins)")
                .font(.game(18))
                .foregroundStyle(.white)
                .contentTransition(.numericText(value: Double(coins)))
                .monospacedDigit()
        }
        .padding(.leading, 6)
        .padding(.trailing, 12)
        .padding(.vertical, 5)
        .background(Capsule().fill(.black.opacity(0.3)))
        .overlay(Capsule().strokeBorder(.white.opacity(0.15), lineWidth: 1.5))
        .animation(.spring(response: 0.4), value: coins)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(coins) coins")
    }
}

/// Row of 3 stars; filled stars pop in one after another when `animated`.
struct StarRow: View {
    let stars: Int
    var size: CGFloat = 18
    var animated = false
    @State private var shown = 0

    var body: some View {
        HStack(spacing: size * 0.15) {
            ForEach(0..<3, id: \.self) { i in
                let filled = i < (animated ? shown : stars)
                Image(systemName: "star.fill")
                    .font(.system(size: i == 1 && animated ? size * 1.25 : size, weight: .black))
                    .foregroundStyle(filled
                                     ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0xFFE08A), Palette.gold],
                                                                    startPoint: .top, endPoint: .bottom))
                                     : AnyShapeStyle(Color.black.opacity(0.3)))
                    .shadow(color: filled ? Palette.goldDark.opacity(0.8) : .clear, radius: 0, y: 2)
                    .scaleEffect(filled ? 1 : 0.85)
                    .offset(y: i == 1 && animated ? -size * 0.2 : 0)
            }
        }
        .task(id: stars) {
            guard animated else { return }
            shown = 0
            for i in 1...max(1, stars) where i <= stars {
                try? await Task.sleep(for: .milliseconds(380))
                withAnimation(.spring(response: 0.35, dampingFraction: 0.45)) { shown = i }
                AudioManager.shared.play(.coin, volume: 0.7)
                HapticsManager.shared.play(.pop)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(stars) of 3 stars")
    }
}
