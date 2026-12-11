import SwiftUI

/// Lifetime numbers and achievements.
struct StatisticsView: View {
    @Environment(AppModel.self) private var app

    private let grid = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        let p = app.store.progress
        let s = p.statistics
        ZStack {
            GameBackground()
            VStack(spacing: 8) {
                ScreenHeader(title: "Statistics") { AudioManager.shared.play(.tap); app.goBack() }
                ScrollView {
                    VStack(spacing: 18) {
                        LazyVGrid(columns: grid, spacing: 12) {
                            StatCard(symbol: "checkmark.seal.fill", title: "Levels Completed",
                                     value: "\(p.completedLevels)/\(app.levels.count)", tint: Palette.mint)
                            StatCard(symbol: "star.fill", title: "Total Stars", value: "\(p.totalStars)", tint: Palette.gold)
                            StatCard(symbol: "textformat.abc", title: "Words Found", value: "\(s.totalWords)", tint: Palette.sky)
                            StatCard(symbol: "sparkles", title: "Bonus Words", value: "\(s.bonusWords)", tint: Color(hex: 0xAE76F0))
                            StatCard(symbol: "dollarsign.circle.fill", title: "Coins", value: "\(p.coins)", tint: Palette.gold)
                            StatCard(symbol: "banknote.fill", title: "Coins Earned", value: "\(s.coinsEarned)", tint: Color(hex: 0x74D67F))
                            StatCard(symbol: "rosette", title: "3-Star Levels", value: "\(p.threeStarLevels)", tint: Palette.coral)
                            StatCard(symbol: "trophy.fill", title: "Total Score", value: "\(p.totalScore)", tint: Color(hex: 0xFF9F4A))
                            StatCard(symbol: "screwdriver.fill", title: "Screws Removed", value: "\(s.screwsRemoved)", tint: Palette.steel)
                            StatCard(symbol: "lightbulb.fill", title: "Hints Used", value: "\(s.hintsUsed)", tint: Color(hex: 0xFF9F4A))
                            StatCard(symbol: "play.fill", title: "Levels Started", value: "\(s.levelsStarted)", tint: Palette.sky)
                            StatCard(symbol: "clock.fill", title: "Play Time", value: Self.format(s.playSeconds), tint: Palette.mint)
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("ACHIEVEMENTS  \(p.achievements.count)/\(Achievement.allCases.count)")
                                .font(.game(12, weight: .bold))
                                .tracking(1.2)
                                .foregroundStyle(.white.opacity(0.55))
                            ForEach(Achievement.allCases) { achievement in
                                AchievementRow(achievement: achievement,
                                               current: achievement.current(in: p),
                                               unlocked: p.achievements.contains(achievement.id))
                            }
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: 640)
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    static func format(_ seconds: Double) -> String {
        let minutes = Int(seconds) / 60
        if minutes < 60 { return "\(minutes)m" }
        return "\(minutes / 60)h \(minutes % 60)m"
    }
}

private struct StatCard: View {
    let symbol: String
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(tint)
            Text(value)
                .font(.game(24))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(title)
                .font(.game(12, weight: .bold))
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(.black.opacity(0.25)))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(tint.opacity(0.3), lineWidth: 1.5))
        .accessibilityElement(children: .combine)
    }
}

private struct AchievementRow: View {
    let achievement: Achievement
    let current: Int
    let unlocked: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: achievement.symbol)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(unlocked ? Palette.ink : .white.opacity(0.5))
                .frame(width: 44, height: 44)
                .background(Circle().fill(unlocked ? AnyShapeStyle(Palette.gold) : AnyShapeStyle(Color.white.opacity(0.1))))
            VStack(alignment: .leading, spacing: 4) {
                Text(achievement.title)
                    .font(.game(16, weight: .bold))
                    .foregroundStyle(.white)
                Text(achievement.detail)
                    .font(.game(12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
                if !unlocked {
                    ProgressBar(value: min(1, Double(current) / Double(achievement.target)))
                        .frame(height: 8)
                }
            }
            Spacer()
            VStack(spacing: 2) {
                if unlocked {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.mint).font(.system(size: 22))
                } else {
                    Text("\(min(current, achievement.target))/\(achievement.target)")
                        .font(.game(12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                }
                HStack(spacing: 3) {
                    CoinIcon(size: 14)
                    Text("\(achievement.reward)").font(.game(12)).foregroundStyle(Palette.gold)
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.black.opacity(unlocked ? 0.3 : 0.18)))
        .accessibilityElement(children: .combine)
    }
}
