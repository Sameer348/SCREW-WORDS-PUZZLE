import Foundation

/// Difficulty tiers used for the level curve and reward balancing.
enum Difficulty: String, Codable, Sendable, CaseIterable {
    case beginner, easy, medium, hard, expert

    var title: String { rawValue.capitalized }

    /// Level number ranges that belong to each tier.
    var range: ClosedRange<Int> {
        switch self {
        case .beginner: 1...10
        case .easy: 11...30
        case .medium: 31...60
        case .hard: 61...80
        case .expert: 81...100
        }
    }
}

/// Static description of one screw as stored in the bundled JSON.
struct ScrewData: Codable, Sendable, Hashable, Identifiable {
    let id: Int
    let letter: String
    /// Normalised position on the board (0...1 on each axis).
    let x: Double
    let y: Double
    /// Number of completed words required before this screw unlocks (0 = free).
    let lock: Int
    /// Number of taps needed to fully unscrew (1 = loose, 2-3 = tight).
    let turns: Int
    /// Plank this screw holds in place.
    let plank: Int
    /// Index into the screw head colour palette.
    let color: Int
}

/// A wooden plank drawn behind a group of screws. It drops off once all its screws are gone.
struct PlankData: Codable, Sendable, Hashable, Identifiable {
    let id: Int
    let x: Double
    let y: Double
    let w: Double
    let h: Double
    let angle: Double
    let style: Int
}

struct LevelReward: Codable, Sendable, Hashable {
    let coins: Int
}

/// One complete, playable level.
struct LevelData: Codable, Sendable, Hashable, Identifiable {
    let id: Int
    let difficulty: Difficulty
    /// Target words, ordered so that solving them in order always unlocks the next.
    let words: [String]
    let columns: Int
    let rows: Int
    let screws: [ScrewData]
    let planks: [PlankData]
    let moveLimit: Int?
    let reward: LevelReward

    /// Fewest possible taps to clear the board.
    var minimumMoves: Int { screws.reduce(0) { $0 + $1.turns } }
}

/// Root object of `levels.json`.
struct LevelPack: Codable, Sendable {
    let version: Int
    let levels: [LevelData]
}
