import Foundation

/// Milestones that pay out coins once. Evaluated locally from `PlayerProgress`.
enum Achievement: String, CaseIterable, Identifiable, Sendable {
    case firstTwist, apprentice, halfway, masterMechanic
    case wordsmith, lexicon, bonusHunter, starCollector, starMagnate, perfectionist, screwdriver

    var id: String { rawValue }

    var title: String {
        switch self {
        case .firstTwist: "First Twist"
        case .apprentice: "Apprentice"
        case .halfway: "Halfway There"
        case .masterMechanic: "Master Mechanic"
        case .wordsmith: "Wordsmith"
        case .lexicon: "Walking Lexicon"
        case .bonusHunter: "Bonus Hunter"
        case .starCollector: "Star Collector"
        case .starMagnate: "Star Magnate"
        case .perfectionist: "Perfectionist"
        case .screwdriver: "Human Screwdriver"
        }
    }

    var detail: String {
        switch self {
        case .firstTwist: "Complete your first level"
        case .apprentice: "Complete 10 levels"
        case .halfway: "Complete 50 levels"
        case .masterMechanic: "Complete all 100 levels"
        case .wordsmith: "Find 50 target words"
        case .lexicon: "Find 250 target words"
        case .bonusHunter: "Find 10 bonus words"
        case .starCollector: "Earn 50 stars"
        case .starMagnate: "Earn 300 stars"
        case .perfectionist: "Earn 3 stars on 10 levels"
        case .screwdriver: "Remove 500 screws"
        }
    }

    var symbol: String {
        switch self {
        case .firstTwist: "wrench.adjustable"
        case .apprentice: "hammer.fill"
        case .halfway: "flag.fill"
        case .masterMechanic: "crown.fill"
        case .wordsmith: "textformat.abc"
        case .lexicon: "book.closed.fill"
        case .bonusHunter: "sparkle.magnifyingglass"
        case .starCollector: "star.fill"
        case .starMagnate: "star.circle.fill"
        case .perfectionist: "rosette"
        case .screwdriver: "screwdriver.fill"
        }
    }

    var reward: Int {
        switch self {
        case .firstTwist: 20
        case .apprentice, .wordsmith, .bonusHunter: 40
        case .starCollector, .perfectionist: 60
        case .halfway, .lexicon, .screwdriver: 100
        case .starMagnate: 150
        case .masterMechanic: 250
        }
    }

    var target: Int {
        switch self {
        case .firstTwist: 1
        case .apprentice, .bonusHunter, .perfectionist: 10
        case .halfway, .wordsmith, .starCollector: 50
        case .masterMechanic: 100
        case .lexicon: 250
        case .starMagnate: 300
        case .screwdriver: 500
        }
    }

    func current(in progress: PlayerProgress) -> Int {
        switch self {
        case .firstTwist, .apprentice, .halfway, .masterMechanic: progress.completedLevels
        case .wordsmith, .lexicon: progress.statistics.totalWords
        case .bonusHunter: progress.statistics.bonusWords
        case .starCollector, .starMagnate: progress.totalStars
        case .perfectionist: progress.threeStarLevels
        case .screwdriver: progress.statistics.screwsRemoved
        }
    }

    func isMet(by progress: PlayerProgress) -> Bool { current(in: progress) >= target }
}
