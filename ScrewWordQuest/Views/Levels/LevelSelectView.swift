import SwiftUI

/// Scrollable map of all 100 levels grouped by difficulty.
struct LevelSelectView: View {
    @Environment(AppModel.self) private var app

    private let columns = [GridItem(.adaptive(minimum: 64, maximum: 86), spacing: 12)]

    var body: some View {
        let store = app.store
        let next = store.nextLevel
        ZStack {
            GameBackground()
            VStack(spacing: 10) {
                ScreenHeader(title: "Levels") { AudioManager.shared.play(.tap); app.go(.home) }
                HStack {
                    Label("\(store.progress.totalStars) / \(app.levels.count * 3)", systemImage: "star.fill")
                        .font(.game(15))
                        .foregroundStyle(Palette.gold)
                    Spacer()
                    CoinBadge(coins: store.coins)
                }
                .padding(.horizontal, 20)

                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 18, pinnedViews: []) {
                            ForEach(Difficulty.allCases, id: \.self) { tier in
                                let tierLevels = app.levels.levels(in: tier)
                                if !tierLevels.isEmpty {
                                    TierHeader(tier: tier)
                                    LazyVGrid(columns: columns, spacing: 12) {
                                        ForEach(tierLevels) { level in
                                            LevelCell(id: level.id,
                                                      stars: store.stars(for: level.id),
                                                      unlocked: store.isUnlocked(level.id),
                                                      isNext: level.id == next,
                                                      hasMoveLimit: level.moveLimit != nil,
                                                      tint: Palette.difficulty(tier)) {
                                                AudioManager.shared.play(.screwSelect)
                                                HapticsManager.shared.play(.select)
                                                app.play(level: level.id)
                                            }
                                            .id(level.id)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                        .frame(maxWidth: 700)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollIndicators(.hidden)
                    .onAppear { proxy.scrollTo(next, anchor: .center) }
                }
            }
        }
    }
}

private struct TierHeader: View {
    let tier: Difficulty

    var body: some View {
        HStack(spacing: 8) {
            Capsule().fill(Palette.difficulty(tier).0).frame(width: 6, height: 22)
            Text(tier.title)
                .font(.game(20))
                .foregroundStyle(.white)
            Text("Levels \(tier.range.lowerBound)–\(tier.range.upperBound)")
                .font(.game(13, weight: .bold))
                .foregroundStyle(.white.opacity(0.55))
        }
        .padding(.top, 6)
    }
}

private struct LevelCell: View {
    let id: Int
    let stars: Int
    let unlocked: Bool
    let isNext: Bool
    let hasMoveLimit: Bool
    let tint: (Color, Color)
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack {
                    Circle()
                        .fill(unlocked
                              ? AnyShapeStyle(RadialGradient(colors: [tint.0.blend(.white, 0.35), tint.0, tint.1],
                                                             center: .init(x: 0.35, y: 0.3), startRadius: 0, endRadius: 40))
                              : AnyShapeStyle(LinearGradient(colors: [Color(hex: 0x5A5F7A), Color(hex: 0x34374F)],
                                                             startPoint: .top, endPoint: .bottom)))
                        .overlay(Circle().strokeBorder(unlocked ? Palette.steelLight : Palette.steelDark, lineWidth: 4))
                        .shadow(color: .black.opacity(0.35), radius: 3, y: 3)
                    if unlocked {
                        Text("\(id)")
                            .font(.game(22, weight: .black))
                            .foregroundStyle(.white)
                            .shadow(color: tint.1, radius: 0, y: 2)
                    } else {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                    if hasMoveLimit && unlocked {
                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(4)
                            .background(Circle().fill(Palette.ink))
                            .offset(x: 22, y: -22)
                    }
                }
                .frame(width: 60, height: 60)
                .scaleEffect(isNext ? 1.08 : 1)
                .overlay {
                    if isNext {
                        Circle().strokeBorder(Palette.gold, lineWidth: 3)
                            .frame(width: 70, height: 70)
                            .shadow(color: Palette.gold, radius: 6)
                    }
                }
                StarRow(stars: stars, size: 11)
                    .opacity(stars > 0 ? 1 : 0.6)
            }
        }
        .buttonStyle(PressableStyle())
        .disabled(!unlocked)
        .accessibilityLabel(unlocked ? "Level \(id), \(stars) stars" : "Level \(id), locked")
    }
}
